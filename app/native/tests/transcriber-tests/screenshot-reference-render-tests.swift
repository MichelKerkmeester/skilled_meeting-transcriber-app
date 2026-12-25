// ───────────────────────────────────────────────────────────────
// MODULE: Screenshot Reference Render Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Draws the screenshot reference: every page, panel and shared component of the app from
// invented fixture data, in Dark, one PNG per state. It is never part of
// the normal gate: the suite is disabled unless TRANSCRIBER_SCREENSHOT_RENDER=1.
//
// Environment:
//   TRANSCRIBER_SCREENSHOT_RENDER=1  enables the suite
//   TRANSCRIBER_SCREENSHOT_ROOT      REQUIRED: the output folder. Screens go to screens/<theme>/ and
//                               components to components/<theme>/, with manifest.tsv beside them.
//   TRANSCRIBER_SCREENSHOT_THEMES    comma separated themes; dark is the only one (default dark)
//   TRANSCRIBER_SCREENSHOT_ONLY      optional comma separated shot names, to redraw a few. A name
//                                    can carry its own terms after an @, see `ShotTerms`, such as
//                                    22-shortcuts@window@150@1410x690 or buttons@hover@grey. Such a
//                                    picture is written as 22-shortcuts--window-150-1410x690.png.
//                                    "pages" stands for the main page of every tab.
//   TRANSCRIBER_SCREENSHOT_PART      optional part of the catalog such as 2/8, for several runs side
//                                    by side. It counts for nothing once ONLY names the shots.
//   TRANSCRIBER_SCREENSHOT_ZOOM      optional zoom percent that replaces every shot's zoom
//   TRANSCRIBER_SCREENSHOT_SIZE      optional size of every window shot: WIDTHxHEIGHT, or
//                                    "scaled" to grow each shot's own size by the zoom. A sheet or
//                                    a gallery always grows with the zoom, and a floating surface
//                                    keeps its size and must equal its picture at 100 percent.
//   TRANSCRIBER_SCREENSHOT_WINDOW=1  draws the Settings pages in the real window with its sidebar
//   TRANSCRIBER_SCREENSHOT_END=1     scrolls every page to its end, for a state that stands below
//                                    the fold at a larger zoom
//   CFFIXED_USER_HOME           REQUIRED: a synthetic home folder. Several pages scan folders
//                               under the home directory, so without it a page would read the
//                               operator's real library. The suite refuses the real home.
import AppKit
import CryptoKit
import EventKit
import AVFoundation
import Foundation
import SQLite3
@testable import TranscriberCore
import SwiftUI
import Testing
@testable import TranscriberApp

// MARK: - 1. SUITE
private let screenshotRenderEnabled = ProcessInfo.processInfo.environment["TRANSCRIBER_SCREENSHOT_RENDER"] == "1"

@MainActor
@Suite("Screenshot reference renders", .serialized, .enabled(if: screenshotRenderEnabled, "Set TRANSCRIBER_SCREENSHOT_RENDER=1 to draw the reference"))
struct ScreenshotReferenceRenderTests {
    enum Theme: String, CaseIterable {
        case dark
    }

    /// One picture: a name, what state it shows, how big it is and how to build it.
    struct Shot {
        var name: String
        var state: String
        /// nil draws the view at its own fitting size, at `fitWidth` wide.
        var size: NSSize?
        var fitWidth: CGFloat = 560
        var zoom: TranscriberZoomStep? = nil
        var prepare: (Fixture) -> Void = { _ in }
        var view: (Fixture) -> AnyView
        /// Runs once the hosted view has laid out in its window, for state that needs the real
        /// window, such as a right click on a registered item region.
        var afterLayout: ((Fixture, NSWindow) -> Void)? = nil
        /// Hosts the view in the Meeting now veil panel instead of a plain window.
        var inVeilPanel = false
        /// What the zoom does to the canvas. Nil follows `size`: a window with one, a sheet without.
        var canvas: ShotCanvas? = nil
        /// The same state in the real window with its sidebar, for a page a shot draws alone.
        var windowView: ((Fixture) -> AnyView)? = nil
        /// The same state over the dimmed main window at the size a run names, for a sheet whose
        /// layout caps itself to the window that presents it. A run that names no size keeps the
        /// sheet alone on its own canvas.
        var sizedWindowView: ((Fixture, NSSize) -> AnyView)? = nil
        /// The empty margin a gallery keeps at its right edge, in points at 100 percent. Content
        /// that reaches into it is wider than its canvas and is reported.
        var clearMargin: CGFloat? = nil
        var terms = ShotTerms()
        /// Keeps the seeded fixture where the name would route the shot to the empty one, for a
        /// search miss that must show the library it searched.
        var keepsSeededFixture = false
        /// Grows the canvas height by the zoom, for a full page measured at 100 percent.
        var scalesHeightWithZoom = false
        /// Grows the whole canvas by the zoom, so a state that needs the wide layout still draws
        /// it at 150 percent and the pair compares as one capture at two scales.
        var growsCanvasWithZoom = false
        /// Grows the canvas height to the height the page's own scroll views report once laid out,
        /// so a full-page picture shows the whole form at every zoom and no static height cuts
        /// the last row. The declared size is the first frame the measurement starts from.
        var measuresFullHeight = false
        /// The view draws the window's sidebar, so a zoom pair can be checked on its width.
        var measuresSidebarWidth = false

        var resolvedCanvas: ShotCanvas { canvas ?? (size == nil ? .sheet : .window) }
    }

    private var environment: [String: String] { ProcessInfo.processInfo.environment }

    private var themes: [Theme] {
        (environment["TRANSCRIBER_SCREENSHOT_THEMES"] ?? "dark")
            .split(separator: ",")
            .compactMap { Theme(rawValue: $0.trimmingCharacters(in: .whitespaces)) }
    }

    private var only: [String]? {
        guard let raw = environment["TRANSCRIBER_SCREENSHOT_ONLY"], !raw.isEmpty else { return nil }
        return raw.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    /// Sets the live zoom without leaving it in the test runner's defaults. Every test process on
    /// this Mac shares them, so a gate that starts during a zoomed picture would run zoomed too.
    /// The fluid scale is 1 unless a shot names one: no picture window drives it.
    private static func setZoom(_ step: TranscriberZoomStep, scale: CGFloat = 1) {
        TranscriberTheme.zoom.set(step)
        TranscriberTheme.zoom.setScale(scale)
        UserDefaults.standard.removeObject(forKey: TranscriberZoom.preferenceKey)
    }

    private var zoomOverride: TranscriberZoomStep? {
        environment["TRANSCRIBER_SCREENSHOT_ZOOM"].flatMap(Int.init).flatMap(TranscriberZoomStep.init(rawValue:))
    }

    /// The size and width a shot is drawn at. A size named for the one shot wins. A window keeps
    /// its size under the zoom, as the operator's does, unless the run names another. A sheet
    /// grows from the zoom it was composed at, and a floating surface never changes.
    private func frame(of shot: Shot, zoom: TranscriberZoomStep) -> (size: NSSize?, fitWidth: CGFloat) {
        if let size = shot.terms.size { return (size, shot.fitWidth) }
        let factor = zoom.factor * (shot.terms.scale ?? 1)
        let growth = factor / (shot.zoom ?? .percent100).factor
        let grown = shot.size.map { NSSize(width: ceil($0.width * growth), height: ceil($0.height * growth)) }
        switch shot.resolvedCanvas {
        case .actualSize:
            return (shot.size, shot.fitWidth)
        case .sheet:
            return (grown, ceil(shot.fitWidth * growth))
        case .window:
            guard let size = shot.size else { return (shot.size, shot.fitWidth) }
            let raw = environment["TRANSCRIBER_SCREENSHOT_SIZE"]
            if raw == "scaled" {
                return (NSSize(width: size.width * factor, height: size.height * factor), shot.fitWidth)
            }
            // A size the run names wins over the shot's own as the base a growing canvas grows
            // from, so a run at another window still draws that window.
            let base = raw.flatMap { ShotTerms.size($0) } ?? size
            if shot.scalesHeightWithZoom {
                return (NSSize(width: base.width, height: ceil(base.height * growth)), shot.fitWidth)
            }
            if shot.growsCanvasWithZoom {
                // The state must draw at this zoom as it does at 100 percent, so the canvas
                // grows with the zoom instead of showing less of the page.
                return (NSSize(width: ceil(base.width * growth), height: ceil(base.height * growth)), ceil(shot.fitWidth * growth))
            }
            return (base, shot.fitWidth)
        }
    }

    /// The shots of one group that this run draws: all of them, or each requested name in the
    /// order of the catalog, once per set of terms.
    private func requested(from shots: [Shot], matched: inout Set<String>) throws -> [Shot] {
        let inWindow = environment["TRANSCRIBER_SCREENSHOT_WINDOW"] == "1"
        // The window size a run names. A sheet with a window form draws over the dimmed main
        // window at it, where its layout caps itself to the window that presents it.
        let runSize = environment["TRANSCRIBER_SCREENSHOT_SIZE"].flatMap { ShotTerms.size($0) }
        var shots = try shots.map { shot in
            guard inWindow, shot.windowView != nil else { return shot }
            return try shot.drawn(["window"], keepsName: true)
        }
        if let only {
            let requests = only.flatMap { request -> [(raw: String, name: String, terms: [String])] in
                let parts = request.split(separator: "@").map(String.init)
                guard let name = parts.first else { return [] }
                let names = name == "pages" ? ScreenCatalog.mainPages : [name]
                return names.map { (raw: request, name: $0, terms: Array(parts.dropFirst())) }
            }
            shots = try shots.flatMap { shot in
                try requests.filter { $0.name == shot.name }.map { request in
                    matched.insert(request.raw)
                    return try shot.drawn(request.terms)
                }
            }
        } else {
            // One run of several side by side takes every nth picture, so their loads stay even.
            let part = (environment["TRANSCRIBER_SCREENSHOT_PART"] ?? "").split(separator: "/").compactMap { Int($0) }
            if part.count == 2, part[1] > 0, (1...part[1]).contains(part[0]) {
                shots = shots.enumerated().filter { $0.offset % part[1] == part[0] - 1 }.map(\.element)
            }
        }
        // A run or a request that names a window size draws a sheet with a window form over the
        // dimmed main window at that size. A request's own size wins over the run's, as the
        // frame does, and a run that names no size keeps the sheet alone.
        return shots.map { shot in
            guard let size = shot.terms.size ?? runSize, let sized = shot.sizedWindowView else { return shot }
            return shot.inSizedWindow(sized, at: size)
        }
    }

    /// Pairs of names that may hold the same bytes in one run, each key the two names sorted and
    /// joined by a bar. Every pair below differs at 100 percent or in its own window and agrees
    /// only under a run condition that hides the difference, so the byte check exempts exactly
    /// these pairs and stays strict for every other pair.
    private static let allowedSameBytes: Set<String> = [
        // The two 520 by 600 fixtures differ in the lower half of the window at 100 percent, and
        // at 150 percent that half stands below the fold, so only the small window at 150 and the
        // end run agree.
        "04-520|04-520-meeting-notes",
        // The drag preview and the task chips differ at 100 percent and at 150 in the full window.
        // Only the end run agrees, where both stand above the foot of the page.
        "04q-notes-drag-1440|04v-notes-tasks-1440",
        // The setup tip strip under the search field differs at 100 percent. At 150 percent the
        // tip draws in neither shot, so the plain and the dismissed page agree there and in the
        // end run.
        "15-dictations|15c-dictations-sync-notice",
        // The held keys cap and the missing access reason differ at 100 percent, at 150 percent
        // and at 1410 by 690. Only the end run agrees, where both stand above the foot.
        "22f-shortcuts-recording-none|22g-shortcuts-recording-five",
        "22i-shortcuts-blocked|22i-shortcuts-blocked-100",
        // The notices list differs at 100 percent and at 150 percent. Only the end run agrees,
        // where both rest on the same foot of the list.
        "23b-about-notices|23c-about-notices-license-open",
        // At 100 percent each draws its own canvas and the three differ. A run that draws every
        // Settings shot in the real window redraws all three as the General page in one window at
        // the run zoom over one prepare, so they agree there and in the end run.
        "23g-settings-page|26-settings-general",
        "23g-settings-page|26e-settings-window-zoom",
        "26-settings-general|26e-settings-window-zoom",
        // The chosen language count differs at 100 percent, at 150 percent and at 1410 by 690.
        // Only the end run agrees, where both rest on the same foot of the form.
        "27-settings-dictation-languages|27-settings-dictation-languages-5",
        // Each calendar shot scrolls its own named state into the window and the three differ at
        // 100 percent and in the window. Only the end run agrees, where the end scroll runs after
        // that scroll and the foot of the page is the same.
        "28a-calendar-accounts|28b-calendar-consent",
        "28a-calendar-accounts|28c-calendar-setup",
        "28b-calendar-consent|28c-calendar-setup",
        // The first shows the sample result under the layout, the second the top of the same page.
        // Only the end run agrees, where both rest on the same foot.
        "57i-templates-preview|57j-templates-1440",
    ]

    @Test("draw every screen and every component in every theme")
    func renderReference() async throws {
        let rootPath = try #require(environment["TRANSCRIBER_SCREENSHOT_ROOT"], "Set TRANSCRIBER_SCREENSHOT_ROOT to the output folder")
        let root = URL(fileURLWithPath: rootPath, isDirectory: true)
        // The account's home comes from the user database, not the environment, so this holds
        // even when HOME is overridden.
        let realHome = String(cString: getpwuid(getuid()).pointee.pw_dir)
        let home = FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL.path
        try #require(
            home != realHome && !home.hasPrefix(realHome + "/"),
            "Set CFFIXED_USER_HOME to a synthetic folder; the home is still \(home)"
        )
        let themes = themes
        try #require(!themes.isEmpty, "TRANSCRIBER_SCREENSHOT_THEMES names no theme")
        // One region for every run, so no picture carries the drawing Mac's region format, such
        // as its locale name in a language menu or its decimal comma in a file size. English for
        // Europe gives the mockups' day-month dates, 24 hour times and a decimal point.
        // The meetings browser starts without a remembered view as well: other test runs on this
        // Mac share the same preferences and can leave a picked view in them.
        UserDefaults.standard.setVolatileDomain(["AppleLocale": "en_150", "AppleLanguages": ["en"],
                                                 MeetingsFolderBrowserMemory.storageKey: ""],
                                                forName: UserDefaults.argumentDomain)
        try #require(Locale.current.identifier == "en_150", "The render locale is \(Locale.current.identifier), not en_150")
        let fixture = try Fixture.make()
        let empty = try Fixture.make(empty: true)
        defer {
            Self.setZoom(.percent100)
            PasteDestinationLogic.fixtureDestinationName = nil
        }
        PasteDestinationLogic.fixtureDestinationName = "Notes"
        Self.setZoom(.percent100)

        var manifest: [String] = ["kind\tname\ttheme\tfile\twidth\theight\tstable\tstate"]
        /// The names each picture's bytes were filed under, by md5, so a run that files two
        /// names with the same bytes fails on the pair.
        var written: [String: [String]] = [:]
        let groups: [(kind: String, shots: [Shot])] = [
            ("screens", ScreenCatalog.shots(empty: empty) + MeetingModelShots.screens() + StateShotCatalog.screens()),
            ("components", ComponentCatalog.shots() + MeetingModelShots.components() + StateShotCatalog.components()),
        ]
        let names = groups.flatMap { $0.shots.map(\.name) }
        for (name, twins) in Dictionary(grouping: names, by: { $0 }).filter({ $0.value.count > 1 }).sorted(by: { $0.key < $1.key }) {
            Issue.record("\(twins.count) pictures are called \(name), so only the last one would be kept")
        }
        var matched: Set<String> = []
        defer {
            ShotScrollBars.show(nil)
            TranscriberTheme.contrast.forced = nil
            TranscriberMotion.setting.forced = nil
            TranscriberFocusModality.shared.setInput(.pointer)
        }
        for group in groups {
            let shots = try requested(from: group.shots, matched: &matched)
            for theme in themes {
                let folder = root.appendingPathComponent(group.kind, isDirectory: true)
                    .appendingPathComponent(theme.rawValue, isDirectory: true)
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                for shot in shots {
                    let target = !shot.keepsSeededFixture && (shot.name.hasSuffix("-empty") || shot.name.contains("-empty-")) ? empty : fixture
                    fixture.reset()
                    empty.reset()
                    // The requested zoom wins over a shot's declared pin: a run that names a zoom
                    // draws every shot at it in the shot's own window, so the --100 and --150
                    // files of one shot are one window at two zooms. The pin only decides the
                    // zoom of a run that names none. One pin is the exception: a 200 pin wins over
                    // the run, so the run that names 100 (or none) draws the shot at 200 under a
                    // --200 name, and the run that names 150 skips it. Every other pin still
                    // yields to the run.
                    let pinned200 = shot.terms.zoom == nil && shot.zoom == .percent200
                    if pinned200, zoomOverride == .percent150 { continue }
                    let zoom = pinned200 ? .percent200 : (shot.terms.zoom ?? zoomOverride ?? shot.zoom ?? .percent100)
                    let fileName = pinned200 ? "\(shot.name)--200" : shot.name
                    let scale = shot.terms.scale ?? 1
                    Self.setZoom(zoom, scale: scale)
                    // The color roles read this setting and not the environment, so a picture never
                    // follows the setting of this Mac.
                    let forcesContrast = shot.terms.increasesContrast || environment["TRANSCRIBER_SCREENSHOT_CONTRAST"] == "1"
                    TranscriberTheme.contrast.forced = forcesContrast
                    // The motion helpers read this setting the same way.
                    let forcesMotion = shot.terms.reducesMotion || environment["TRANSCRIBER_SCREENSHOT_MOTION"] == "1"
                    TranscriberMotion.setting.forced = forcesMotion
                    shot.prepare(target)
                    // The chat coordinator loads its source choices on a task, as the app does.
                    // A picture waits for that load before the first capture, so an attachment
                    // chip names its meeting in every run instead of racing the capture.
                    await target.controller.meetingChatCoordinator.refreshChoices()
                    // A shot that only says a meeting records means the sample recording.
                    if target.appState.isMeetingRecording, target.appState.activeMeetingCaptureID == nil {
                        target.appState.activeMeetingCaptureID = target.recordingMeetingID
                    }
                    // A live shot reads one clock everywhere: the bar's pinned elapsed text and
                    // the running line of the live transcript, held at the same seconds so two
                    // runs of the shot give equal bytes.
                    if target.appState.isMeetingRecording, target.appState.meetingRecordedTime == nil {
                        target.seedMeetingRecordedTime()
                    }
                    target.seedPageVisits(hasEarlierPage: target === fixture)
                    let endRequested = shot.terms.scrollsToEnd || environment["TRANSCRIBER_SCREENSHOT_END"] == "1"
                    // A shot that forces a drag draws the dragged row where the hand left it, and
                    // the end scroll would move that row out of sight, a state no drag shows. It
                    // draws no end form, and a stale file of its name is removed, as for an end
                    // form that proves nothing.
                    if endRequested, target.meetingNotesEditorRender?.dragBlockIndex != nil {
                        let stale = folder.appendingPathComponent("\(fileName).png")
                        if FileManager.default.fileExists(atPath: stale.path) {
                            try? FileManager.default.removeItem(at: stale)
                        }
                        continue
                    }
                    let scrollsToEnd = endRequested
                    // The end scroll runs after the hook and its layout passes, so a page anchor
                    // the hook set has already scrolled and cannot pull the picture back.
                    let hook: ((NSWindow) -> Void)? = shot.afterLayout.map { afterLayout in
                        { window in afterLayout(target, window) }
                    }
                    let endScroll: ((NSWindow) -> Void)? = scrollsToEnd ? { ScreenCatalog.scrollToEnd($0) } : nil
                    // The shot's own terms decide whether the page keeps its legacy scroll bar.
                    let showsBar = shot.terms.showsScrollBars
                    ShotScrollBars.show(showsBar ? .legacy : .overlay)
                    let canvas = frame(of: shot, zoom: zoom)
                    let result = await Capture.stable(shot.terms.applied(to: shot.view(target)), size: canvas.size, fitWidth: canvas.fitWidth,
                                                      density: shot.terms.density, inVeilPanel: shot.inVeilPanel,
                                                      paintsBackground: shot.resolvedCanvas != .actualSize, afterLayout: hook,
                                                      endScroll: endScroll, measuresFullHeight: shot.measuresFullHeight)
                    // A floating surface stands outside the window zoom, so not one byte may differ.
                    if shot.resolvedCanvas == .actualSize, zoom != .percent100 || scale != 1, let picture = result.picture {
                        Self.setZoom(.percent100)
                        let plain = await Capture.stable(shot.terms.applied(to: shot.view(target)), size: canvas.size, fitWidth: canvas.fitWidth,
                                                         density: shot.terms.density, inVeilPanel: shot.inVeilPanel,
                                                         paintsBackground: shot.resolvedCanvas != .actualSize, afterLayout: hook,
                                                         endScroll: endScroll, measuresFullHeight: shot.measuresFullHeight)
                        // A turning spinner is never twice the same, so then only the size can be compared.
                        let comparesBytes = result.stable && plain.stable
                        let isSame = comparesBytes ? Capture.isEqual(picture, plain.picture)
                            : picture.pixelsWide == plain.picture?.pixelsWide && picture.pixelsHigh == plain.picture?.pixelsHigh
                        if !comparesBytes { print("SCREENSHOT-RENDER compared only the size of \(shot.name), it moves") }
                        if !isSame {
                            Issue.record("\(shot.name) floats outside the window and still changes at \(zoom.rawValue) percent, scale \(scale)")
                        }
                    }
                    // An end picture whose bytes equal its plain form proves nothing about the
                    // state below the fold, so it is not filed and a stale file of its name is
                    // removed. The plain form draws at the same zoom without the end scroll, as
                    // the zoom comparison draws its plain form. A moving picture is still filed,
                    // because two renders of it cannot prove equality.
                    if scrollsToEnd, let endPicture = result.picture {
                        Self.setZoom(zoom, scale: scale)
                        let plain = await Capture.stable(shot.terms.applied(to: shot.view(target)), size: canvas.size, fitWidth: canvas.fitWidth,
                                                         density: shot.terms.density, inVeilPanel: shot.inVeilPanel,
                                                         paintsBackground: shot.resolvedCanvas != .actualSize, afterLayout: hook,
                                                         endScroll: nil, measuresFullHeight: shot.measuresFullHeight)
                        Self.setZoom(.percent100)
                        if result.stable && plain.stable, Capture.isEqual(endPicture, plain.picture) {
                            let stale = folder.appendingPathComponent("\(fileName).png")
                            if FileManager.default.fileExists(atPath: stale.path) {
                                try? FileManager.default.removeItem(at: stale)
                            }
                            continue
                        }
                    }
                    Self.setZoom(.percent100)
                    guard var picture = result.picture else {
                        Issue.record("\(shot.name) drew nothing in \(theme.rawValue)")
                        continue
                    }
                    if let margin = shot.clearMargin {
                        let factor = shot.resolvedCanvas == .actualSize ? 1 : zoom.factor * scale
                        // The capture holds exactly density pixels for each point, so the margin
                        // in points converts to pixels once.
                        if !Capture.hasClearRightEdge(picture, points: margin * factor, density: shot.terms.density) {
                            Issue.record("\(shot.name) is wider than its canvas of \(Int(canvas.fitWidth)) points at \(zoom.rawValue) percent")
                        }
                    }
                    if shot.terms.isGrey || environment["TRANSCRIBER_SCREENSHOT_GREY"] == "1" { picture = Capture.grey(picture) }
                    let url = folder.appendingPathComponent("\(fileName).png")
                    let data = try #require(picture.representation(using: .png, properties: [:]))
                    try data.write(to: url)
                    // Two names of one run may not hold the same bytes: a pair that agrees proves
                    // nothing about either name. Floating surfaces compare at 100 against 150
                    // under one name by design, so only different names are duplicates here.
                    let digest = Insecure.MD5.hash(data: data).map { String(format: "%02x", $0) }.joined()
                    for previous in written[digest] ?? [] where previous != fileName
                        && !Self.allowedSameBytes.contains([previous, fileName].sorted().joined(separator: "|")) {
                        Issue.record("\(previous) and \(fileName) hold the same bytes, so one name of the pair proves nothing")
                    }
                    written[digest, default: []].append(fileName)
                    try Self.checkZoomPair(of: shot, writtenAt: url, in: folder)
                    manifest.append([
                        group.kind, fileName, theme.rawValue,
                        "\(group.kind)/\(theme.rawValue)/\(fileName).png",
                        "\(picture.pixelsWide)", "\(picture.pixelsHigh)",
                        result.stable ? "stable" : "moving", shot.state,
                    ].joined(separator: "\t"))
                }
            }
        }
        for request in only ?? [] where !matched.contains(request) {
            Issue.record("no picture is called \(request)")
        }
        let manifestURL = root.appendingPathComponent("manifest.tsv")
        try (manifest.joined(separator: "\n") + "\n").write(to: manifestURL, atomically: true, encoding: .utf8)
        print("SCREENSHOT-RENDER wrote \(manifest.count - 1) pictures to \(root.path)")
    }

    /// A --100 and a --150 file of one shot must not hold the same bytes: a pair that agrees
    /// proves no scale. Beyond the bytes, a sheet must come out half as large again in pixels and
    /// a window shot that draws the sidebar must show it half as wide again, so a pair that only
    /// differs in its ground is caught too. Floating surfaces are exempt, they stand outside the
    /// zoom by design, except the Meeting now veil, which grows with it. A canvas that grows with
    /// the zoom compares as one capture at two scales, and a name that pins the canvas size
    /// compares bytes only.
    private static func checkZoomPair(of shot: Shot, writtenAt url: URL, in folder: URL) throws {
        guard shot.resolvedCanvas != .actualSize || shot.inVeilPanel,
              let twin = zoomTwin(of: shot.name) else { return }
        let twinURL = folder.appendingPathComponent("\(twin).png")
        guard FileManager.default.fileExists(atPath: twinURL.path) else { return }
        let data = try Data(contentsOf: url), twinData = try Data(contentsOf: twinURL)
        if data == twinData {
            Issue.record("\(shot.name) and \(twin) hold the same bytes, so the pair proves no scale")
            return
        }
        // A size term pins the canvas of both files, so the pair compares bytes only.
        guard !namePinsCanvasSize(shot.name), !namePinsCanvasSize(twin),
              let picture = NSBitmapImageRep(data: data), let twinPicture = NSBitmapImageRep(data: twinData) else { return }
        let (hundred, fifty) = zoomTerm(in: shot.name) == "100" ? (picture, twinPicture) : (twinPicture, picture)
        // Rounding accumulates over the many scaled lengths of a page, so the ratio allows two
        // percent beside a two pixel floor; a pair that does not scale at all falls far outside it.
        func agrees(_ wide: Int, _ narrow: Int) -> Bool {
            abs(CGFloat(wide) - 1.5 * CGFloat(narrow)) <= max(2, 0.03 * CGFloat(narrow))
        }
        switch shot.resolvedCanvas {
        case .sheet:
            // A sheet grows with the zoom in both dimensions.
            if !agrees(fifty.pixelsWide, hundred.pixelsWide) || !agrees(fifty.pixelsHigh, hundred.pixelsHigh) {
                Issue.record("\(shot.name) and \(twin) are \(hundred.pixelsWide)x\(hundred.pixelsHigh) and \(fifty.pixelsWide)x\(fifty.pixelsHigh), so the pair is not one capture at two scales")
            }
        case .window:
            if shot.scalesHeightWithZoom {
                // A full page keeps its width and grows only its height by the zoom.
                if abs(fifty.pixelsWide - hundred.pixelsWide) > 1 || !agrees(fifty.pixelsHigh, hundred.pixelsHigh) {
                    Issue.record("\(shot.name) and \(twin) are \(hundred.pixelsWide)x\(hundred.pixelsHigh) and \(fifty.pixelsWide)x\(fifty.pixelsHigh), so the pair is not one capture at two scales")
                }
                return
            }
            if shot.growsCanvasWithZoom {
                // The canvas grows with the zoom, so the pair is one capture at two scales.
                if !agrees(fifty.pixelsWide, hundred.pixelsWide) || !agrees(fifty.pixelsHigh, hundred.pixelsHigh) {
                    Issue.record("\(shot.name) and \(twin) are \(hundred.pixelsWide)x\(hundred.pixelsHigh) and \(fifty.pixelsWide)x\(fifty.pixelsHigh), so the pair is not one capture at two scales")
                }
                return
            }
            guard shot.measuresSidebarWidth,
                  let narrow = sidebarWidth(in: hundred), let wide = sidebarWidth(in: fifty) else { return }
            if !agrees(wide, narrow) {
                Issue.record("\(shot.name) and \(twin) draw the sidebar \(narrow) and \(wide) pixels wide, so the pair proves no scale")
            }
        case .actualSize:
            break
        }
    }

    /// The zoom term a picture name carries after its `--`, nil when it carries none.
    private static func zoomTerm(in name: String) -> String? {
        guard let range = name.range(of: "--") else { return nil }
        return name[range.upperBound...].split(separator: "-").first(where: { $0 == "100" || $0 == "150" }).map(String.init)
    }

    /// Whether the name carries a canvas size term, which pins the pixel size of the pair.
    private static func namePinsCanvasSize(_ name: String) -> Bool {
        guard let range = name.range(of: "--") else { return false }
        return name[range.upperBound...].split(separator: "-").contains(where: { ShotTerms.size(String($0)) != nil })
    }

    /// The width of the window's sidebar in the picture, in pixels: over a sample of rows, the
    /// first column where the ground at the left edge gives way, which is the hairline that closes
    /// the sidebar. Rows that hold a plate answer earlier, so the widest answer wins. Nil when no
    /// plausible edge is found, and then the pair compares bytes only.
    private static func sidebarWidth(in picture: NSBitmapImageRep) -> Int? {
        guard let data = picture.bitmapData, !picture.isPlanar, picture.bitsPerSample == 8,
              picture.pixelsWide > 80, picture.pixelsHigh > 40 else { return nil }
        let samples = picture.samplesPerPixel
        var widest = 0
        for row in 0..<9 {
            let y = picture.pixelsHigh * (row + 1) / 10
            let rowStart = y * picture.bytesPerRow
            var edge: Int?
            for x in 1..<picture.pixelsWide {
                var differs = false
                for sample in 0..<samples {
                    let left = Int(data[rowStart + sample])
                    let here = Int(data[rowStart + x * samples + sample])
                    if abs(here - left) > 12 { differs = true; break }
                }
                if differs { edge = x; break }
            }
            if let edge { widest = max(widest, edge) }
        }
        guard widest >= 40, widest < picture.pixelsWide * 3 / 5 else { return nil }
        return widest
    }

    /// The name of the same picture at the other zoom of a --100/--150 pair, nil when the name
    /// carries no zoom term of its own.
    private static func zoomTwin(of name: String) -> String? {
        guard let range = name.range(of: "--") else { return nil }
        let base = String(name[..<range.lowerBound])
        var terms = name[range.upperBound...].split(separator: "-").map(String.init)
        guard let index = terms.firstIndex(where: { $0 == "100" || $0 == "150" }) else { return nil }
        terms[index] = terms[index] == "100" ? "150" : "100"
        return base + "--" + terms.joined(separator: "-")
    }
}

// MARK: - 1b. SHOT TERMS
/// How the canvas of a shot answers to the window zoom.
enum ShotCanvas {
    /// The app window: its size is the person's, so the zoom leaves less room in it.
    case window
    /// A sheet, a panel or a gallery: it grows with what it holds.
    case sheet
    /// A floating surface outside the window, which the zoom never touches.
    case actualSize
}

/// The conditions one picture is drawn under, beside its state. A request names them after the
/// shot, each behind an @:
///
///   150                a zoom step in percent
///   scale90            the fluid scale in percent, one of its steps from 90 to 112
///   1410x690           the size of the canvas
///   window             a Settings page in the real window with its sidebar, at 1225 by 800
///   bars               scroll bars that always show, as with a mouse
///   contrast           Increase Contrast
///   still              Reduce Motion
///   grey               the picture without its colors
///   2x                 two pixels for each point
///   end                every page scrolled to its end, so a state below the fold shows
///   hover, pressed, focused, disabled, selected, rest
///                      every control that reads the forced state, best used on a gallery
struct ShotTerms {
    struct Unknown: Error, CustomStringConvertible {
        let description: String
    }

    var zoom: TranscriberZoomStep?
    /// The share a main window's width would add, nil for none.
    var scale: CGFloat?
    var size: NSSize?
    var showsScrollBars = false
    var increasesContrast = false
    var reducesMotion = false
    var isGrey = false
    var density = 1
    var forced: TranscriberForcedInteractionState?
    /// Scrolls every page to its end, for a state that stands below the fold at a larger zoom.
    var scrollsToEnd = false

    static func size(_ raw: String) -> NSSize? {
        let parts = raw.split(separator: "x").compactMap { Double($0) }
        guard parts.count == 2, parts[0] > 0, parts[1] > 0 else { return nil }
        return NSSize(width: parts[0], height: parts[1])
    }

    private static let forcedStates: [String: TranscriberForcedInteractionState] = [
        "rest": .rest, "hover": .hover, "pressed": .pressed, "focused": .focused, "disabled": .disabled, "selected": .selected,
    ]

    private static func fluidScale(_ term: String) -> CGFloat? {
        guard term.hasPrefix("scale"), let percent = Int(term.dropFirst("scale".count)),
              (Int(TranscriberFluidScale.narrowPercent)...Int(TranscriberFluidScale.widePercent)).contains(percent),
              percent % Int(TranscriberFluidScale.percentStep) == 0 else { return nil }
        return CGFloat(percent) / 100
    }

    mutating func add(_ term: String) throws {
        if let step = Int(term).flatMap(TranscriberZoomStep.init(rawValue:)) {
            zoom = step
        } else if let fluid = Self.fluidScale(term) {
            scale = fluid
        } else if let forced = Self.forcedStates[term] {
            self.forced = forced
        } else {
            switch term {
            case "bars": showsScrollBars = true
            case "contrast": increasesContrast = true
            case "still": reducesMotion = true
            case "grey": isGrey = true
            case "2x": density = 2
            case "end": scrollsToEnd = true
            default:
                guard let size = Self.size(term) else { throw Unknown(description: "\(term) is no term of a picture, see ShotTerms") }
                self.size = size
            }
        }
    }

    /// The view under the settings SwiftUI hands down. A menu stands in a window of its own and
    /// does not read them.
    @MainActor
    func applied(to view: AnyView) -> AnyView {
        var view = view
        if let forced { view = AnyView(view.environment(\.transcriberForcedInteractionState, forced)) }
        // The public values are get-only in this SDK, so the private key stands in for the
        // contrast environment. The color roles also read the theme's forced contrast flag, and
        // the motion helpers read the forced reduce-motion flag, which the draw loop sets from
        // these terms, so a still picture needs no private reduce-motion key that no part reads.
        if increasesContrast { view = AnyView(view.environment(\._colorSchemeContrast, .increased)) }
        if reducesMotion { TranscriberMotion.setting.forced = true }
        return view
    }
}

/// Answers for the scroll bar style of this Mac while a picture is drawn, so a mouse on the desk
/// changes no picture and one picture can show the bars. Nil gives the system its answer back.
@MainActor
enum ShotScrollBars {
    private nonisolated(unsafe) static var style: NSScroller.Style?

    private static let install: Void = {
        let selector = #selector(getter: NSScroller.preferredScrollerStyle)
        guard let method = class_getClassMethod(NSScroller.self, selector) else { return }
        typealias Getter = @convention(c) (AnyObject, Selector) -> Int
        let system = unsafeBitCast(method_getImplementation(method), to: Getter.self)
        let answer: @convention(block) (AnyObject) -> Int = { scroller in style?.rawValue ?? system(scroller, selector) }
        method_setImplementation(method, imp_implementationWithBlock(answer))
    }()

    static func show(_ style: NSScroller.Style?) {
        _ = install
        guard style != self.style else { return }
        self.style = style
        NotificationCenter.default.post(name: NSScroller.preferredScrollerStyleDidChangeNotification, object: nil)
    }
}

/// Checks the picture host itself. It draws nothing on a page, so it belongs to the normal gate.
@MainActor
@Suite("Screenshot picture host")
struct ScreenshotPictureHostTests {
    private func shot(size: NSSize? = nil) -> ScreenshotReferenceRenderTests.Shot {
        .init(name: "sample", state: "A sample", size: size, view: { _ in AnyView(EmptyView()) })
    }

    @Test("a request sets its zoom, size and conditions and names the picture after them")
    func requestTerms() throws {
        let drawn = try shot().drawn(["150", "1410x690", "bars", "contrast", "still", "grey", "2x", "hover"])
        #expect(drawn.name == "sample--150-1410x690-bars-contrast-still-grey-2x-hover")
        #expect(drawn.terms.zoom == .percent150)
        #expect(drawn.terms.size == NSSize(width: 1410, height: 690))
        #expect(drawn.terms.showsScrollBars && drawn.terms.increasesContrast && drawn.terms.reducesMotion && drawn.terms.isGrey)
        #expect(drawn.terms.density == 2)
        #expect(drawn.terms.forced == .hover)
        #expect(try shot().drawn([]).name == "sample")
        let ended = try shot().drawn(["150", "end"])
        #expect(ended.name == "sample--150-end")
        #expect(ended.terms.zoom == .percent150)
        #expect(ended.terms.scrollsToEnd)
    }

    @Test("a request names the fluid scale of its picture, on one of its steps")
    func scaleTerm() throws {
        let drawn = try shot().drawn(["scale90"])
        #expect(drawn.name == "sample--scale90")
        #expect(drawn.terms.scale == 0.9)
        #expect(try shot().drawn([]).terms.scale == nil)
        #expect(throws: ShotTerms.Unknown.self) { try shot().drawn(["scale91"]) }
        #expect(throws: ShotTerms.Unknown.self) { try shot().drawn(["scale120"]) }
    }

    @Test("an unknown term and a window for a part are refused")
    func unknownTerms() {
        #expect(throws: ShotTerms.Unknown.self) { try shot().drawn(["huge"]) }
        #expect(throws: ShotTerms.Unknown.self) { try shot().drawn(["0x600"]) }
        #expect(throws: ShotTerms.Unknown.self) { try shot().drawn(["window"]) }
    }

    @Test("a page keeps its window and a part has a canvas that grows")
    func canvases() {
        #expect(shot(size: ScreenCatalog.window).resolvedCanvas == .window)
        #expect(shot().resolvedCanvas == .sheet)
        #expect(shot().atActualSize().resolvedCanvas == .actualSize)
    }

    @Test("a sheet with a window form keeps its name and takes the window canvas at the named size")
    func sizedWindowForm() throws {
        let sheet = shot()
        #expect(sheet.sizedWindowView == nil)
        let withForm = sheet.overSizedWindow { _, _ in AnyView(EmptyView()) }
        #expect(withForm.name == "sample")
        #expect(withForm.resolvedCanvas == .sheet)
        let formed = withForm.inSizedWindow(try #require(withForm.sizedWindowView), at: NSSize(width: 1410, height: 690))
        #expect(formed.name == "sample")
        #expect(formed.resolvedCanvas == .window)
        #expect(formed.size == NSSize(width: 1410, height: 690))
        #expect(formed.sizedWindowView == nil)
    }

    @Test("content in the right margin of a gallery is found, and two pictures compare by byte")
    func pictureChecks() throws {
        func picture(markAt x: Int?) throws -> NSBitmapImageRep {
            let bitmap = try #require(NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: 40, pixelsHigh: 10, bitsPerSample: 8, samplesPerPixel: 4,
                hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 160, bitsPerPixel: 32))
            let data = try #require(bitmap.bitmapData)
            for index in 0..<1_600 { data[index] = 20 }
            if let x { data[5 * 160 + x * 4] = 200 }
            return bitmap
        }
        let plain = try picture(markAt: nil)
        #expect(Capture.hasClearRightEdge(plain, points: 10, density: 1))
        #expect(Capture.hasClearRightEdge(try picture(markAt: 29), points: 10, density: 1))
        #expect(!Capture.hasClearRightEdge(try picture(markAt: 30), points: 10, density: 1))
        #expect(!Capture.hasClearRightEdge(try picture(markAt: 25), points: 10, density: 2))
        #expect(Capture.isEqual(plain, try picture(markAt: nil)))
        #expect(!Capture.isEqual(plain, try picture(markAt: 3)))
        #expect(!Capture.isEqual(plain, nil))
    }
}

// MARK: - 2. FIXTURE
/// A controller over a temporary store and config, seeded with invented meetings, a folder,
/// dictations, people with stored voices and dictionary words. Nothing here reads or writes the
/// operator's library.
@MainActor
final class Fixture {
    let controller: TranscriberController
    let store: DictationStore
    let support: URL
    /// The config the fixture was seeded with, put back by `reset`, so no picture's provider,
    /// key, hotkey or folder setting leaks into the next picture.
    private let seededConfig: AppConfig
    var openMeetingID: Int64 = 0
    /// Chats a shot saved, deleted again by `reset` so no later picture, such as global search,
    /// finds them.
    private var savedChats: [UUID] = []
    /// The app's chat coordinator while a shot draws a stalled answer, put back by `reset`.
    private var replacedChat: MeetingChatCoordinator?
    private var answering: Task<Void, Never>?
    /// A search the Chat list starts with, for the filtered picture.
    var chatSearch: String?
    /// A search the Meetings or Dictations list starts with.
    var listSearch: String?
    var settingsActionsOpen = false
    var settingsMeetingsJump: String?
    var settingsFormLoading = false
    /// A search the global search panel opens with over the window.
    var panelSearch: String?
    var transcriptMeetingID: Int64 = 0
    var recordingMeetingID: Int64 = 0
    /// Folded parents or a rename the next dashboard opens its sidebar on.
    var sidebarRenderState: SidebarRenderState?
    var playerMeetingID: Int64 = 0
    var processingMeetingID: Int64 = 0
    var recordingPath: String = ""
    /// Render-only pins for the approved meeting page boards. The running app never sets them.
    var meetingPlayerPreview: MeetingPlayerRenderPreview?
    var meetingRecordingElapsedText: String?
    var meetingPageRenderDocumentMode: MeetingDocumentMode?
    var meetingTranscriptRenderFind: MeetingTranscriptRenderFind?
    var meetingPersonCardRender: MeetingPersonCardRender?
    var meetingNotesEditorRender: NotesEditorRenderState?
    var meetingManualNotesEditorRender: NotesEditorRenderState?
    private var boardMeetingIDs: [Int64] = []
    private var boardFolderIDs: [Int64] = []
    /// The moment the Meetings list treats as now, so the invented meetings fall on the drawn day.
    var todayNow: Date?
    /// Whether the finished group draws open for one picture; nil leaves the local state in charge.
    var finishedExpanded: Bool?
    /// The settled scroll state of the Today band's card row for one picture, in cards; nil
    /// leaves the live scroll geometry in charge.
    var stripRender: TodayStripRenderState?
    /// The state the widgets editor draws in on the real Appearance page; nil leaves the live
    /// editor in charge.
    var widgetsEditorRender: WidgetsEditorRenderState?
    /// The list stop one picture highlights without a click; nil leaves the list selection in charge.
    var renderSelection: MeetingsListItemID?
    /// Invented meetings added on a fixture day for a picture, deleted again by reset.
    private var seededTodayMeetingIDs: [Int64] = []
    /// The shared widget store's own boards before a picture seeded it, put back by reset.
    private var seededWidgetsOriginal: MyWidgets.Stored?
    var openPanel: MeetingsListOpenPanel = .none
    /// Whether the chat panel draws opened on its conversation, for the expanded panel picture.
    var chatPanelExpanded = false
    /// Text typed into that panel as it opens, for a picture of a filtered panel.
    var openPanelQuery: String?
    var openPanelPage: MeetingDetailActionItem.ID?
    /// A seeded meeting marked failed for one picture, put back by reset.
    var failedMeetingID: Int64?
    /// Whether a failed start took the sample recording out of its recording status.
    var endedRecordingMeeting = false
    /// The recording of a resumed part without text. The page stops naming it once reset removes the file.
    var untranscribedPart: URL?
    /// The People row the screen opens on, for a picture of one person's actions.
    var peopleSelection: String?
    /// The People name the screen opens mid-edit, and the person whose meetings fold out.
    var peopleEdit: PeopleInitialEdit?
    var peopleExpanded: String?
    /// A search, selection or recording row the Shortcuts page draws itself in.
    var shortcutsPreview: ShortcutsRenderPreview?
    /// Set while the open meeting sits in the folder for the folder shot, so reset files it back.
    var movedOpenMeeting = false
    /// The nested folder and the meeting moved into it for the folder grouping pictures, put
    /// back by reset.
    var groupingChildFolderID: Int64?
    var groupingMovedMeetingID: Int64?
    var groupingMovedMeetingParentID: Int64?
    /// A third folder level under the nested folder, for the long path header picture.
    var groupingGrandchildFolderID: Int64?
    /// The folder sections the Meetings list draws folded, for the collapsed section picture.
    var collapsedSections: Set<String>?
    /// What the folder browser renders pin: view, sort, icon size, selection and folds.
    var browserRender: MeetingsFolderBrowserRenderState?
    /// Folders and meetings seeded for the folder browser pictures, removed again by reset.
    private var browserSeededFolderIDs: [Int64] = []
    private var browserSeededMeetingIDs: [Int64] = []
    /// The model the Models page selects as it appears.
    var modelsSelection: ModelsListEntry.Kind?
    /// A chip menu the Models page draws open, for the row picture.
    /// Set while a Models shot draws the invented model library, so reset puts the scan back.
    var seededModels = false
    /// Set while the open meeting carries the full markdown notes, so reset puts its own notes back.
    var showsFullMarkdown = false
    /// The state the Templates page opens in for the Templates page pictures.
    var templatesRenderState: TemplatesPageRenderState?
    /// The notes and transcripts replaced for the global search result fixtures, restored by reset.
    private var betaSearchOriginals: [(id: Int64, notes: String, transcript: String)] = []
    /// The synthetic database and explicit choice for the speaker picker fixture.
    var speakerPickerDatabaseURL: URL?
    var speakerPickerSelectedPersonID: String?
    /// The review fixture's seeded recording meeting and the cleared recording path, put back by reset.
    private var reviewSeededMeetingID: Int64?
    /// The extra meetings and the hand-set email the People show-more picture adds, removed by reset.
    private var peopleSeededMeetingIDs: [Int64] = []
    private var peopleManualEmailID: String?
    private var reviewClearedRecordingID: Int64?
    /// Set while a shot replaced the recording meeting's manual notes, put back by reset.
    private var replacedRecordingManualNotes = false
    /// The sidebar model a picture draws from. Reset replaces it so no compact state leaks.
    var sidebarPresentation = DashboardSidebarPresentation()
    /// The Calendars settings a picture pins, put back by reset with the sample accounts.
    var calendarRender: SettingsCalendarRenderState?
    /// The overlay theme a picture draws with; nil uses the stored selection.
    var overlayThemeID: String?
    /// The Meeting now veil states a render cannot reach by clicking or by macOS permission.
    var veilBlocked = false
    var veilCaptureMode: MeetingCaptureMode?

    var appState: AppState { controller.appState }

    /// Invented calendar reader shared with the preview sample library.
    static var calendarReader: CalendarReader { SampleLibrary.calendarReader }

    /// The open meeting with the full markdown notes, as the pane is given it.
    var fullMarkdownMeeting: MeetingRecord? {
        guard let meeting = meeting(openMeetingID) else { return nil }
        return MeetingRecord(id: meeting.id, title: meeting.title, startTime: meeting.startTime,
                             durationSeconds: meeting.durationSeconds, rawTranscript: meeting.rawTranscript,
                             formattedNotes: SampleLibrary.fullMarkdownNotes, wordCount: meeting.wordCount, folderID: nil,
                             status: .completed, selectedTemplateName: "Product sync")
    }

    /// Opens the open meeting's page with the full markdown notes in place of its own.
    func openFullMarkdown() {
        try? store.updateMeetingNotes(id: openMeetingID, formattedNotes: SampleLibrary.fullMarkdownNotes)
        showsFullMarkdown = true
        open(meeting: openMeetingID)
    }

    /// The open meeting with the long notes, as the pane is given it.
    var longNotesMeeting: MeetingRecord? {
        guard let meeting = meeting(openMeetingID) else { return nil }
        return MeetingRecord(id: meeting.id, title: meeting.title, startTime: meeting.startTime,
                             durationSeconds: meeting.durationSeconds, rawTranscript: meeting.rawTranscript,
                             formattedNotes: SampleLibrary.longNotes, wordCount: meeting.wordCount, folderID: nil,
                             status: .completed, selectedTemplateName: "Product sync")
    }

    private init(library: SampleLibrary) {
        self.controller = library.controller
        self.seededConfig = library.controller.config
        // The app in front of the render machine must not reach a picture.
        library.controller.pasteDestinationName = { "Mail" }
        self.store = library.store
        self.support = library.support
        self.openMeetingID = library.openMeetingID
        self.transcriptMeetingID = library.transcriptMeetingID
        self.playerMeetingID = library.playerMeetingID
        self.recordingMeetingID = library.recordingMeetingID
        self.processingMeetingID = library.processingMeetingID
        self.recordingPath = library.recordingPath
    }

    static func make(empty: Bool = false) throws -> Fixture {
        let support = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-screenshot-render-\(UUID().uuidString)", isDirectory: true)
        let library = try SampleLibrary.make(
            support: support,
            vault: TestCredentialVault.forDirectory(support),
            empty: empty
        )
        return Fixture(library: library)
    }

    /// Which registered item a reference picture right-clicks: the nth from the top, or the
    /// lowest one that is in view from top to bottom.
    enum ItemPick {
        case index(Int)
        case lowest
    }

    /// Right-clicks a real item region once the window has laid out, the way the window's own
    /// monitor does: the menu carries the surface's own builder output and anchors to the row's
    /// registered frame. `pushing` then opens one of its second-level pages.
    func openItemContextMenu(in window: NSWindow, where matches: (String) -> Bool, pick: ItemPick = .index(0),
                             pushing pageActionID: String? = nil, sourceLocation: SourceLocation = #_sourceLocation) {
        TranscriberContextMenuCoordinator.closeAll()
        let bounds = CGRect(origin: .zero, size: window.contentView?.bounds.size ?? .zero)
        let regions = TranscriberSecondaryClickRegistry.shared.registrations
            .filter { $0.windowID == ObjectIdentifier(window) && matches($0.itemID) }
            .compactMap { region in region.currentFrame().map { (region, $0) } }
            .filter { _, frame in
                guard case .lowest = pick else { return true }
                return frame.minY >= bounds.minY && frame.maxY <= bounds.maxY
            }
            .map { ($0.0, $0.1.intersection(bounds)) }
            // At the minimum window size a row runs past the right edge, so a row counts when its
            // visible part is on screen, and the click lands inside that visible part.
            .filter { !$0.1.isNull && $0.1.width > 0 && $0.1.height > 0 }
            .sorted { ($0.1.minY, $0.1.minX) < ($1.1.minY, $1.1.minX) }
        let chosen: (TranscriberSecondaryClickRegistry.Registration, CGRect)?
        switch pick {
        case .index(let index): chosen = regions.indices.contains(index) ? regions[index] : nil
        case .lowest: chosen = regions.last
        }
        guard let (region, registeredFrame) = chosen else {
            // A pull-down trigger opens the same Menu panel from the trigger registry.
            if TranscriberMenuTriggerRegistry.shared.open(matching: matches, in: window) { return }
            Issue.record("no registered item region to right-click; \(regions.count) matched", sourceLocation: sourceLocation)
            return
        }
        // At a larger zoom the anchored row can stand below the fold of the canvas, where its
        // menu would open off the picture. Scroll the scroll views that hold the row so it comes
        // into view, then read its frame again for the press.
        func scrollViews(_ view: NSView) -> [NSScrollView] {
            (view as? NSScrollView).map { [$0] } ?? view.subviews.flatMap(scrollViews)
        }
        for scroll in window.contentView.map(scrollViews) ?? [] {
            guard let document = scroll.documentView else { continue }
            let rect = document.convert(registeredFrame, from: nil)
            guard document.bounds.intersects(rect) else { continue }
            document.scrollToVisible(rect)
        }
        window.contentView?.layoutSubtreeIfNeeded()
        let frame = region.currentFrame().map { $0.intersection(bounds) } ?? registeredFrame
        guard !frame.isNull, frame.width > 0, frame.height > 0 else {
            Issue.record("the row to right-click scrolled out of view", sourceLocation: sourceLocation)
            return
        }
        // The lowest row is clicked near its far end, so its name stays readable beside the menu.
        var x = frame.minX + min(40, frame.width / 4)
        if case .lowest = pick { x = frame.maxX - 40 }
        region.onPress(frame, CGPoint(x: x, y: frame.midY))
        let coordinator = TranscriberContextMenuCoordinator.coordinator(for: window)
        guard coordinator.request != nil else {
            Issue.record("the right click on \(region.itemID) opened no menu", sourceLocation: sourceLocation)
            return
        }
        if let pageActionID {
            // The host draws the menu a layout pass after the press, so the page is pushed there
            // once the panel is up.
            Task { @MainActor in
                for _ in 0..<10 {
                    if TranscriberMenuPanelHost.shared.run(actionID: pageActionID) { return }
                    try? await Task.sleep(for: .milliseconds(20))
                }
                Issue.record("\(region.itemID) has no \(pageActionID) action")
            }
        }
    }

    /// The page history a picture draws its back and forward chevrons from: one page before the
    /// one it shows, or none in a new library. Without it the order of a run decides them.
    func seedPageVisits(hasEarlierPage: Bool) {
        var visits = DashboardVisits()
        if hasEarlierPage { visits.record(DashboardVisit(tab: .insights, location: .library, page: .browser)) }
        visits.record(appState.pageVisit)
        appState.pageVisits = visits
    }

    /// Back to a calm dashboard between shots, so no state leaks from one picture to the next.
    func reset() {
        let state = appState
        TranscriberContextMenuCoordinator.closeAll()
        TranscriberMenuPanelHost.shared.close(notify: false)
        // A custom panel lives in a window of its own, so one left open would lie over the next
        // picture the same way a menu panel would.
        TranscriberCustomPanelHost.shared.close(notify: false)
        // A picture of a keyboard ring sets the input of the whole app, so every picture starts
        // from the pointer again.
        TranscriberFocusModality.shared.setInput(.pointer)
        MeetingChatWaitingStatus.shufflesPhrases = false
        MeetingModelShots.reset(self)
        SettingsStateShots.reset(self)
        state.failedDictations = []
        state.searchQuery = ""
        state.globalSearchPresented = false
        // The Dictionary's filter outlives its page, so one picture's search would narrow the next.
        DictionaryBrowserState.shared.query = DictionaryQuery()
        DictionaryBrowserState.shared.openState = .none
        state.meetingNowOverlay = nil
        // No shot keeps a permission answer, so one picture's snapshot cannot leak into the next.
        state.interactionPermissionSnapshot = nil
        state.meetingRecordedTime = nil
        state.meetingLevel = MeetingLevelMeter()
        overlayThemeID = nil
        veilBlocked = false
        veilCaptureMode = nil
        state.selectedTab = .meetings
        state.chatPageMode = .chat
        state.selectedSettingsPane = .general
        state.selectedSettingsTab = .general
        state.selectedModelsCategory = .dictation
        if showsFullMarkdown {
            try? store.updateMeetingNotes(id: openMeetingID, formattedNotes: SampleLibrary.notes)
            showsFullMarkdown = false
        }
        if replacedRecordingManualNotes {
            try? store.updateMeetingManualNotes(id: recordingMeetingID, manualNotes: SampleLibrary.recordingManualNotes)
            replacedRecordingManualNotes = false
        }
        if movedOpenMeeting {
            controller.moveMeeting(id: openMeetingID, toFolder: nil)
            movedOpenMeeting = false
        }
        if let grandchild = groupingGrandchildFolderID {
            try? store.deleteFolder(id: grandchild)
            groupingGrandchildFolderID = nil
        }
        if let child = groupingChildFolderID {
            if let moved = groupingMovedMeetingID, let parent = groupingMovedMeetingParentID {
                try? store.moveMeeting(id: moved, toFolder: parent)
            }
            try? store.deleteFolder(id: child)
            groupingChildFolderID = nil
            groupingMovedMeetingID = nil
            groupingMovedMeetingParentID = nil
            controller.syncAppState()
        }
        if !browserSeededMeetingIDs.isEmpty {
            for id in browserSeededMeetingIDs { try? store.deleteMeeting(id: id) }
            browserSeededMeetingIDs = []
        }
        for id in browserSeededFolderIDs.reversed() { try? store.deleteFolder(id: id) }
        browserSeededFolderIDs = []
        if browserRender != nil || state.folderBrowserLocation != .all {
            state.folderBrowserHistory = FolderBrowserHistory()
        }
        browserRender = nil
        state.selectedFolderID = nil
        state.selectedMeetingID = nil
        state.selectedMeetingRecord = nil
        state.meetingsNavigationState = .browser
        state.meetingChatDocumentTarget = nil
        if let original = replacedChat {
            controller.meetingChatCoordinator.stop()
            answering?.cancel(); answering = nil
            controller.meetingChatCoordinator = original
            replacedChat = nil
            // The stalled answer's chat was created by the coordinator, not by `saveChat`.
            savedChats += (try? MeetingChatStore(databaseURL: store.resolvedDatabaseURL).sessions().map(\.id)) ?? []
        }
        chatSearch = nil
        listSearch = nil
        settingsActionsOpen = false
        settingsMeetingsJump = nil
        settingsFormLoading = false
        panelSearch = nil
        if !savedChats.isEmpty {
            controller.meetingChatCoordinator.showIndex()
            let chats = MeetingChatStore(databaseURL: store.resolvedDatabaseURL)
            for id in Set(savedChats) { try? chats.deleteSession(id: id) }
            controller.meetingChatCoordinator.reload()
            savedChats = []
        }
        // A render draft or quote is written into the shared coordinator when the chat view
        // appears, so clear both here: no later picture shows another picture's typed question.
        controller.meetingChatCoordinator.showIndex()
        controller.meetingChatCoordinator.composerDraft = ""
        controller.meetingChatCoordinator.setComposerQuote(nil)
        state.meetingSearchTarget = nil
        state.meetingsActivity = .meetings
        controller.insightsRenderSnapshot = nil
        state.insightsReturnTab = .meetings
        state.widgetsPageScreen = .widgets
        state.insightsInitialSection = .words
        state.privateMode = false
        state.pendingFeatureTourInvitation = nil
        state.activeFeatureTour = nil
        if !seededTodayMeetingIDs.isEmpty {
            for id in seededTodayMeetingIDs { try? store.deleteMeeting(id: id) }
            seededTodayMeetingIDs = []
        }
        controller.syncAppState()
        state.upcomingCalendarEvents = []
        state.laterCalendarEvents = []
        state.calendarAccess = nil
        // Every setting a picture changed goes back to the seeded config, so no picture's
        // provider, key, hotkey or folder setting leaks into the next.
        controller.updateConfig { $0 = seededConfig }
        state.isMeetingRecording = false
        state.isMeetingRecordingPaused = false
        state.activeMeetingCaptureID = nil
        state.meetingStartStatus = nil
        state.meetingStartFailure = nil
        state.meetingCaptureStatus = MeetingCaptureStatus()
        sidebarRenderState = nil
        state.discardableStopMeetingIDs = []
        state.liveMeetingTranscript = ""
        state.liveMeetingTranscriptOwnerID = nil
        state.liveMeetingPartialYou = ""
        state.liveMeetingPartialOthers = ""
        // The moment every page treats as now, so a picture never reads the wall clock: the
        // fixture day, which a shot's own prepare moves when its state needs another day.
        todayNow = SampleLibrary.base
        finishedExpanded = nil
        stripRender = nil
        widgetsEditorRender = nil
        if let original = seededWidgetsOriginal {
            // The widgets pictures seed the shared store, so the next picture reads the operator's
            // own boards back, not the seeded ones.
            MyWidgets.shared.replace(original)
            seededWidgetsOriginal = nil
        }
        collapsedSections = nil
        renderSelection = nil
        openPanel = .none
        chatPanelExpanded = false
        openPanelQuery = nil
        openPanelPage = nil
        if endedRecordingMeeting {
            try? store.updateMeetingStatus(id: recordingMeetingID, status: .recording)
            endedRecordingMeeting = false
            controller.syncAppState()
        }
        if let untranscribedPart {
            try? FileManager.default.removeItem(at: untranscribedPart)
            self.untranscribedPart = nil
        }
        if let failedMeetingID {
            try? store.updateMeetingStatus(id: failedMeetingID, status: .completed)
            self.failedMeetingID = nil
            controller.syncAppState()
        }
        peopleSelection = nil
        peopleEdit = nil
        peopleExpanded = nil
        modelsSelection = nil
        if seededModels {
            seededModels = false
            let library = state.modelLibrary
            controller.settingsAvailabilityScan = { SettingsModelAvailability.scan(claudeCodePath: $0) }
            library.downloadingModels = []
            library.downloadProgress = [:]
            library.isDownloadingLiveCaptionModel = false
            library.liveCaptionDownloadProgress = 0
            library.latestCleanupReleases = CleanupModelCatalog.bundledLatest
            library.reconcile(SettingsModelAvailability())
            state.settingsModelAvailability = SettingsModelAvailability()
            controller.refreshSettingsModelAvailability(force: true)
        }
        shortcutsPreview = nil
        state.sparkleUpdateStatus = .idle
        templatesRenderState = nil
        if !betaSearchOriginals.isEmpty {
            for original in betaSearchOriginals {
                try? store.updateMeetingNotes(id: original.id, formattedNotes: original.notes)
                try? store.updateMeetingTranscript(id: original.id, rawTranscript: original.transcript)
            }
            betaSearchOriginals = []
        }
        for id in peopleSeededMeetingIDs { try? store.deleteMeeting(id: id) }
        peopleSeededMeetingIDs = []
        if let id = peopleManualEmailID {
            try? store.setManualEmail(personID: id, to: nil)
            peopleManualEmailID = nil
        }
        if let id = reviewSeededMeetingID {
            try? store.deleteMeeting(id: id)
            reviewSeededMeetingID = nil
        }
        if let id = reviewClearedRecordingID {
            try? store.updateMeetingSavedRecordingPath(id: id, path: recordingPath)
            reviewClearedRecordingID = nil
        }
        appState.folderDrag.clear()
        appState.filingNotice = nil
        sidebarPresentation = DashboardSidebarPresentation()
        if calendarRender != nil {
            calendarRender = nil
            controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: SampleLibrary.calendarAccounts)
            controller.calendarWriteConsentStore = CalendarWriteConsentStore(defaults: nil)
            controller.microsoftCalendarConfiguredProvider = { true }
            controller.microsoftCalendarClientIDProvider = { "fixture-client-id" }
            controller.calendarAccountFetcher = nil
            controller.refreshCalendarAccounts()
            appState.calendarProviderRequests = 0
            appState.upcomingCalendarEvents = []
        }
        meetingPlayerPreview = nil
        meetingRecordingElapsedText = nil
        meetingPageRenderDocumentMode = nil
        meetingTranscriptRenderFind = nil
        meetingPersonCardRender = nil
        meetingNotesEditorRender = nil
        meetingManualNotesEditorRender = nil
        state.meetingProcessingStageByMeeting = [:]
        state.meetingRetranscriptions = [:]
        for id in boardMeetingIDs { try? store.deleteMeeting(id: id) }
        boardMeetingIDs = []
        for id in boardFolderIDs.reversed() { try? store.deleteFolder(id: id) }
        boardFolderIDs = []
        controller.syncAppState()
    }

    /// Gives eight invented meetings exact match counts, a distinguishing sentence after the hit
    /// and dates descending from 9 Oct to 2 Oct, so the count column and order stay deterministic.
    func seedBetaSearchNotes() {
        let fixtures: [(title: String, notes: String)] = [
            ("Zorvane quarterly planning", "The team plans to ship the beta on Friday, 10 Oct. The beta budget is approved and the beta launch stays on track."),
            ("Vantor budget review", "Later the group will agree on the beta budget today."),
            ("Quillet design review", "This afternoon we will send beta invites to five partners. The beta list is ready and the beta page is live."),
            ("Brennix Labs onboarding", "Next week we will enable the beta for new hires. The beta guides are ready and the beta rollout starts Monday."),
            ("Telodo roadmap sync", "After the review we will move the beta to November."),
            ("Fen-Karu launch retro", "For now we will keep the beta open another week. The beta feedback is useful and the beta group meets again."),
            ("Silparth hiring loop", "From Monday we will staff the beta support rotation. The beta rota is ready and the beta team starts soon."),
            ("Orvel partner check-in", "Once legal signs we will join the beta after legal review. The beta contract is signed and the beta access is open."),
        ]
        guard let meetings = try? store.recentMeetings(limit: 50) else { return }
        for (title, notes) in fixtures {
            guard let meeting = meetings.first(where: { $0.title == title }) else { continue }
            betaSearchOriginals.append((meeting.id, meeting.formattedNotes, meeting.rawTranscript))
            try? store.updateMeetingNotes(id: meeting.id, formattedNotes: notes)
            try? store.updateMeetingTranscript(id: meeting.id, rawTranscript: "Synthetic fixture transcript.")
        }
    }

    /// Builds the speaker picker fixture database: three people, two of them sharing a display
    /// name, each attached to a different meeting so their row carries a meeting cue.
    func seedSpeakerPickerBoard() {
        let url = support.appendingPathComponent("speaker-picker-board.db")
        try? FileManager.default.removeItem(at: url)
        let store = DictationStore(databaseURL: url)
        try? store.migrateIfNeeded()
        var db: OpaquePointer?
        if sqlite3_open(url.path, &db) == SQLITE_OK {
            let sql = """
                INSERT INTO meeting_people(id, display_name) VALUES
                    ('person:picker-avery-1', 'Avery Quinn'),
                    ('person:picker-avery-2', 'Avery Quinn'),
                    ('person:picker-sam', 'Sam Ortega')
                """
            sqlite3_exec(db, sql, nil, nil, nil)
            sqlite3_close(db)
        }
        let rows: [(title: String, daysBefore: Double, identifier: String, name: String, personID: String)] = [
            ("Quillet design review", 1, "contact:picker-avery-1", "Avery Quinn", "person:picker-avery-1"),
            ("Telodo roadmap", 3, "contact:picker-avery-2", "Avery Quinn", "person:picker-avery-2"),
            ("Brennix onboarding", 2, "contact:picker-sam", "Sam Ortega", "person:picker-sam"),
        ]
        for row in rows {
            let start = SampleLibrary.base.addingTimeInterval(-row.daysBefore * 86_400 - 3_600)
            guard let id = try? store.insertMeeting(
                title: row.title, calendarEventID: nil, startTime: start,
                endTime: start.addingTimeInterval(1_920), rawTranscript: "synthetic",
                formattedNotes: "", micAudioPath: nil, systemAudioPath: nil
            ) else { continue }
            try? store.attachMeetingParticipant(
                meetingID: id,
                participant: MeetingParticipantDraft(
                    participantIdentifier: row.identifier, displayName: row.name,
                    emailAddress: nil, personID: row.personID
                )
            )
        }
        speakerPickerDatabaseURL = url
        speakerPickerSelectedPersonID = "person:picker-avery-1"
    }

    /// Gives the review fixture its one eligible recording: Quillet design review on 8 Oct 2026
    /// for 32 minutes, while the library's own recording meeting sits aside for the shot.
    func seedReviewBoardCandidate() {
        try? store.updateMeetingSavedRecordingPath(id: playerMeetingID, path: nil)
        reviewClearedRecordingID = playerMeetingID
        let start = Date(timeIntervalSince1970: 1_791_453_600)
        reviewSeededMeetingID = try? store.insertMeeting(
            title: "Quillet design review", calendarEventID: nil, startTime: start,
            endTime: start.addingTimeInterval(1_920), rawTranscript: SampleLibrary.transcript,
            formattedNotes: SampleLibrary.notes, micAudioPath: nil, systemAudioPath: nil,
            savedRecordingPath: recordingPath
        )
    }

    /// Gives the first fixture person enough invented meetings to fold out the show-more action,
    /// and a hand-set email so its Source chip reads Manual. Reset removes both.
    func seedPeopleShowMore() -> (first: String?, second: String?) {
        let first = (try? store.searchMeetingPeople(query: SampleLibrary.people[0]).first?.personID).flatMap { $0 }
        let second = (try? store.searchMeetingPeople(query: SampleLibrary.people[1]).first?.personID).flatMap { $0 }
        guard let first else { return (nil, second) }
        let start = SampleLibrary.base.addingTimeInterval(-86_400 * 40)
        for index in 0..<8 {
            let begin = start.addingTimeInterval(Double(index) * 86_400)
            guard let id = try? store.insertMeeting(
                title: "Weekly sync \(index + 1)", calendarEventID: nil, startTime: begin,
                endTime: begin.addingTimeInterval(1_800), rawTranscript: "", formattedNotes: "",
                micAudioPath: nil, systemAudioPath: nil, savedRecordingPath: nil
            ) else { continue }
            peopleSeededMeetingIDs.append(id)
            try? store.attachMeetingParticipant(meetingID: id, participant: MeetingParticipantDraft(
                participantIdentifier: "manual:fixture-show-more", displayName: SampleLibrary.people[0], personID: first))
        }
        try? store.setManualEmail(personID: first, to: "avery.quinn@example.com")
        peopleManualEmailID = first
        controller.syncAppState()
        return (first, second)
    }

    /// Adds the two invented custom templates to the fixture config, one prompt-only and one
    /// structured, and makes the structured template the default. `reset` puts the seeded config
    /// back, so the templates leave with the picture.
    func seedTemplates() {
        _ = controller.updateConfig {
            $0.customMeetingTemplates = [SampleLibrary.promptOnlyTemplate, SampleLibrary.structuredTemplate]
            $0.defaultMeetingTemplateID = SampleLibrary.structuredTemplateID
        }
    }

    /// An invented model library, read through the controller's availability scan as the app
    /// reads its own: Parakeet Unified and Whisper Small, Gemma 4 E2B and the live caption model
    /// on disk, and the first published cleanup model one build behind the newest. No network
    /// check runs, so the update stays.
    func seedModelLibrary() {
        seededModels = true
        let library = appState.modelLibrary
        var snapshot = SettingsModelAvailability()
        // Apple Speech needs no download; the scan lists it wherever macOS offers it.
        snapshot.backendIDs = Set((BackendOption.systemManaged + [.parakeetUnified, .whisperSmall]).map { $0.backend + ":" + $0.model })
        snapshot.gemmaIDs = [Gemma4LiteRTModel.e2b.rawValue]
        snapshot.liveCaptionIDs = [MeetingLiveCaptionBackend.parakeetRealtimeEOU.rawValue]
        if let pair = CleanupModelCatalog.bundledLatest.sorted(by: { $0.key < $1.key }).first {
            let (id, latest) = (pair.key, pair.value)
            let installed = CleanupModelRelease(slot: latest.slot, version: "previous", sequence: latest.sequence - 1,
                                                runtime: latest.runtime, latest.repo, latest.revision,
                                                latest.files.map { ($0.path, $0.size, $0.sha256) })
            snapshot.postProcessorIDs = [id]
            snapshot.postProcessorReleases = [id: installed]
            library.latestCleanupReleases[id] = latest
        }
        // The fixture's own moment, never the wall clock, so two runs draw the same update state.
        library.cleanupCatalogCheckedAt = SampleLibrary.base
        controller.settingsAvailabilityScan = { _ in snapshot }
        appState.settingsModelAvailability = snapshot
        library.reconcile(snapshot)
    }

    /// The Models page on one category, with the invented library and a model selected.
    func showModels(_ category: ModelsCategory, selecting kind: ModelsListEntry.Kind? = nil) {
        seedModelLibrary()
        appState.selectedModelsCategory = category
        modelsSelection = kind
        show(.models)
    }

    /// The id of the cleanup model the invented library holds one build behind.
    static var updatableCleanupID: String {
        CleanupModelCatalog.bundledLatest.keys.sorted().first ?? ""
    }

    /// Opens one tab of the main window. Settings, Models, Shortcuts and About are sections of
    /// the Settings page, so those open that page on its section.
    func show(_ tab: DashboardTab) {
        switch tab {
        case .settings:
            appState.selectedSettingsTab = SettingsTab(appState.selectedSettingsPane)
            appState.selectedTab = .settings
        case .models:
            appState.selectedSettingsTab = .models
            appState.selectedTab = .settings
        case .shortcuts:
            appState.selectedSettingsTab = .shortcuts
            appState.selectedTab = .settings
        case .about:
            appState.selectedSettingsTab = .about
            appState.selectedTab = .settings
        default: appState.selectedTab = tab
        }
        controller.syncAppState()
    }

    /// Opens the Insights page on a fixed snapshot, so a render does not depend on the fixture
    /// store's figures.
    func showInsights(_ snapshot: InsightsSnapshot, section: InsightsSection = .words) {
        controller.insightsRenderSnapshot = snapshot
        show(.insights)
        appState.achievements = InsightsBoardFixture.achievements(snapshot)
        appState.insightsInitialSection = section
        appState.insightsReturnTab = .meetings
    }

    /// Saves one answered question about the first meeting as a chat and returns its id. The
    /// session is dated from the fixture day, not the wall clock, so the history row reads the
    /// same time in every run.
    @discardableResult
    private func saveChat(question: String, answer: String, title: String? = nil) throws -> UUID {
        let chats = MeetingChatStore(databaseURL: store.resolvedDatabaseURL)
        let session = try chats.createSession(scope: .init(selection: .meetings([openMeetingID])), title: title ?? question)
        let turn = try chats.beginTurn(sessionID: session.id, question: question, scope: session.scope,
                                       provider: "openai", model: "gpt-5.5")
        _ = try chats.finishTurn(turnID: turn.id, answer: answer, citations: [], dependencies: [])
        try chats.updateSession(id: session.id, title: title, scope: nil)
        try backdate(session.id, to: SampleLibrary.base)
        savedChats.append(session.id)
        return session.id
    }

    /// Opens a saved one-question conversation about the first meeting on the Chat page.
    /// Invented keys for two hosted providers, so the model picker lists more than one group.
    /// The fixture's config is temporary and no request is ever sent.
    func connectChatProviders() {
        _ = controller.updateConfig {
            $0.meetingSummaryBackend = MeetingSummaryBackendOption.anthropic.backend
            $0.anthropicAPIKey = "fixture-anthropic-key"
            $0.openAIAPIKey = "fixture-openai-key"
        }
    }

    /// Two invented custom templates for the skills pictures, one written by hand and one imported,
    /// and the Hiring template hidden from the menu, so every group and badge shows. `reset` puts
    /// the seeded config back, so the templates and the hidden list leave with the picture.
    func addChatSkills() {
        _ = controller.updateConfig {
            $0.customMeetingTemplates = SampleLibrary.chatSkillTemplates
            $0.chatHiddenSkillIDs = SampleLibrary.chatHiddenSkillIDs
        }
    }

    func openChatConversation() {
        do {
            let id = try saveChat(question: "What's still open after the planning meeting?",
                                  answer: """
                Two decisions are still open.

                - **Budget split.** The team agreed on the quarter's goals. Next week they'll decide how much to spend on hiring and tooling.
                - **Launch date.** The team will pick a date once the store approves the screenshots.
                """,
                                  title: "Quarterly planning follow-ups")
            controller.meetingChatCoordinator.selectChat(id: id)
            controller.meetingChatCoordinator.reload()
        } catch {
            Issue.record(error)
        }
    }

    /// Invented tilde-relative terminal folders for the Terminal pictures, as the approved board
    /// shows them. Nothing reads or prepares these folders in a render.
    func useTerminalFolderExamples() {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        _ = controller.updateConfig {
            $0.agentTerminalFolder = home + "/Documents/Zorvane/Planning"
            $0.agentTerminalSkillFolder = home + "/Documents/Skilled Transcriber/Skills"
        }
    }

    /// Saves one answered chat per question, each `daysApart` days older than the one before, and
    /// leaves the Chat page on its list. The list's now is the fixture's fixed day, so the
    /// pictures read the same on every run.
    func saveChats<Questions: Sequence<String>>(_ questions: Questions, daysApart: Double) {
        let now = SampleLibrary.base
        todayNow = now
        do {
            for (index, question) in questions.enumerated() {
                let id = try saveChat(question: question, answer: "An invented answer for the picture.")
                try backdate(id, to: now.addingTimeInterval(-Double(index) * daysApart * 86_400 - Double(index) * 600))
            }
            controller.meetingChatCoordinator.reload()
        } catch {
            Issue.record(error)
        }
    }

    /// Moves a saved chat's last change back in time, so the list groups it under an earlier day.
    private func backdate(_ id: UUID, to date: Date) throws {
        guard var session = try MeetingChatStore(databaseURL: store.resolvedDatabaseURL).sessions().first(where: { $0.id == id }) else { return }
        session.updatedAt = date
        try store.withChatDatabase { db in
            try MeetingChatSQL.execute("UPDATE meeting_chat_sessions SET body=?,updated_at=? WHERE id=?",
                                       [.text(try MeetingChatSQL.encode(session)), .real(date.timeIntervalSince1970), .text(id.uuidString)], db: db)
        }
    }

    /// The fixture store's fixed clock: every session the wall clock dated stands back on the
    /// fixture day, set synchronously, and the history reloads so the list reads the fixed day
    /// too. The coordinator dates its own sessions with the wall clock on every update, so a
    /// zoom pair would read two times. The fixture re-dates them after each update and once
    /// more right before the capture.
    func backdateOpenChats() {
        do {
            let chats = MeetingChatStore(databaseURL: store.resolvedDatabaseURL)
            for session in try chats.sessions() where session.updatedAt > SampleLibrary.base {
                try backdate(session.id, to: SampleLibrary.base)
            }
            controller.meetingChatCoordinator.reload()
        } catch {
            Issue.record(error)
        }
    }

    /// Asks a question in a chat about the first meeting through a coordinator whose model never
    /// answers, so the page draws the streaming state. send returns once the turn is launched
    /// and the history refreshed, so every session it dated with the wall clock stands in the
    /// store when it returns. The task sets them back to the fixture day synchronously after
    /// that update and the shot re-dates them once more right before the capture, so both zooms
    /// read one time and no polling loop races the capture.
    func startAnswering() {
        let original = controller.meetingChatCoordinator
        let chat = MeetingChatCoordinator(databaseURL: store.resolvedDatabaseURL, generator: StalledChatGenerator())
        controller.meetingChatCoordinator = chat
        replacedChat = original
        chat.startDraft(scope: .init(selection: .meetings([openMeetingID])))
        answering = Task {
            await chat.send(question: "Draft the follow-up email for the planning meeting", config: AppConfig())
            backdateOpenChats()
        }
    }

    /// Opens one meeting's page.
    func open(meeting id: Int64) {
        // The fixture day, so the meetings column beside the page groups by Today and Yesterday.
        todayNow = SampleLibrary.base.addingTimeInterval(1_800)
        appState.selectedTab = .meetings
        appState.selectedMeetingID = id
        appState.meetingsNavigationState = .document(id)
        controller.syncAppState()
    }

    /// The Settings page as it draws its content, with the same render states as the dashboard.
    var settingsWindow: AnyView {
        AnyView(
            SettingsPageView(appState: appState, controller: controller)
                .environment(\.settingsActionsRenderOpen, settingsActionsOpen)
                .environment(\.settingsMeetingsJumpRender, settingsMeetingsJump)
                .environment(\.settingsFormRenderLoading, settingsFormLoading)
                .environment(\.modelsListInitialSelection, modelsSelection)
                .environment(\.meetingsListOpenPanel, openPanel)
                .environment(\.shortcutsRenderPreview, shortcutsPreview)
                .environment(\.transcriberPresetSearch, listSearch)
                .environment(\.settingsCalendarRenderState, calendarRender)
                .environment(\.widgetsEditorRenderState, widgetsEditorRender)
        )
    }

    /// The Meeting now veil as its full-display panel draws it, with the permission state fixed so
    /// no render reads the drawing Mac's microphone access.
    var meetingVeil: AnyView {
        AnyView(
            MeetingDisplayContent(appState: appState, controller: controller, blocked: veilBlocked,
                                  previewMode: veilCaptureMode)
                .environment(\.meetingNowFrozenNow, todayNow)
                .environment(\.overlayArtworkThemeOverride, overlayThemeID.map { OverlayThemeCatalog.named($0) })
        )
    }

    enum CalendarExample {
        case accounts, consent, setup, newEvent, editEvent, empty, loading, jump, denied
    }

    /// The Meetings settings with invented accounts, one writable calendar and one event.
    func showCalendars(_ example: CalendarExample) {
        let google = SampleLibrary.calendarAccounts[0], microsoft = SampleLibrary.calendarAccounts[1]
        let calendar = CalendarAccountCalendar(id: "primary", accountID: google.id, name: "Work", isPrimary: true,
                                               colorHex: nil, accessRole: "writer", onlineMeetingProvider: nil)
        var event = testEvent(id: "sample-event", title: "Design review", start: SampleLibrary.base.addingTimeInterval(660),
                              calendarID: calendar.id, accountID: google.id)
        // The page lists only events with a meeting link until its switch is turned off.
        event.meetingURL = URL(string: "https://meet.google.com/abc-defg-hij")
        let connected = example != .empty && example != .loading
        controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: connected ? [google, microsoft] : [])
        controller.calendarWriteConsentStore = CalendarWriteConsentStore(defaults: nil, initialConsent: [google.id: true])
        controller.microsoftCalendarConfiguredProvider = { example != .setup }
        controller.microsoftCalendarClientIDProvider = { example == .setup ? "" : "fixture-client-id" }
        controller.calendarAccountFetcher = { account, _, _ in
            account.id == google.id ? CalendarAccountFetchResult(calendars: [calendar], events: [event]) : CalendarAccountFetchResult()
        }
        controller.refreshCalendarAccounts()
        if example == .loading { appState.calendarProviderRequests = 1 }

        let forms = CalendarEventForms()
        let client = RecordingEditingClient()
        if example == .newEvent {
            let model = CalendarNewEventModel(day: SampleLibrary.base, targets: [CalendarEventWriteTarget(account: google, calendar: calendar)],
                                              client: client, isWriteConsented: true, now: SampleLibrary.base)
            model.draft.title = "Design review"
            model.draft.location = "Studio 3"
            forms.open(model)
        } else if example == .editEvent {
            let editor = CalendarEventEditorModel(event: event, calendar: calendar, account: google, client: client, isWriteConsented: true)
            forms.open(editor, editing: true)
            editor.error = "The connection was lost. Try again."
        }
        calendarRender = SettingsCalendarRenderState(macAccess: example != .denied, forms: forms,
                                                     pendingConsent: example == .consent ? microsoft : nil,
                                                     setupExpanded: example == .setup,
                                                     jumpSection: example == .jump ? "Calendars" : nil)
        appState.selectedSettingsPane = .meetings
        show(.settings)
        // Set the rows synchronously as well as after the read: an async fill lands after some
        // captures and not others, and the same shot would draw different bytes in two runs.
        // The invented day has passed, so the read itself leaves the event out.
        appState.upcomingCalendarEvents = connected ? [event] : []
        Task {
            await controller.refreshUpcomingCalendarEvents()
            appState.upcomingCalendarEvents = connected ? [event] : []
        }
    }

    /// The dashboard as the main window draws it.
    var dashboard: AnyView {
        AnyView(
            DashboardRootView(appState: appState, controller: controller, sidebarPresentation: sidebarPresentation)
                .environment(\.meetingsTodayNow, todayNow)
                .environment(\.meetingNowFrozenNow, todayNow)
                .environment(\.overlayArtworkThemeOverride, overlayThemeID.map { OverlayThemeCatalog.named($0) })
                .environment(\.meetingsTodayFinishedExpanded, finishedExpanded)
                .environment(\.meetingsTodayStripRender, stripRender)
                .environment(\.widgetsEditorRenderState, widgetsEditorRender)
                .environment(\.meetingsListRenderSelection, renderSelection)
                .environment(\.meetingsListCollapsedSections, collapsedSections)
                .environment(\.meetingsFolderBrowserRender, browserRender)
                .environment(\.meetingsListOpenPanel, openPanel)
                .environment(\.chatPanelRenderExpanded, chatPanelExpanded)
                .environment(\.meetingsListOpenPanelQuery, openPanelQuery)
                .environment(\.meetingsListOpenPanelPage, openPanelPage)
                .environment(\.peopleInitialSelection, peopleSelection)
                .environment(\.peopleInitialEdit, peopleEdit)
                .environment(\.peopleInitialExpanded, peopleExpanded)
                .environment(\.chatIndexPresetSearch, chatSearch)
                .environment(\.modelsListInitialSelection, modelsSelection)
                .environment(\.shortcutsRenderPreview, shortcutsPreview)
                .environment(\.templatesPageRenderState, templatesRenderState)
                .environment(\.transcriberPresetSearch, listSearch)
                .environment(\.globalSearchPresetSearch, panelSearch)
                .environment(\.meetingPlayerRenderPreview, meetingPlayerPreview)
                .environment(\.meetingRecordingElapsedText, meetingRecordingElapsedText)
                .environment(\.sidebarRenderState, sidebarRenderState)
                .environment(\.meetingPageRenderDocumentMode, meetingPageRenderDocumentMode)
                .environment(\.meetingTranscriptRenderFind, meetingTranscriptRenderFind)
                .environment(\.meetingPersonCardRender, meetingPersonCardRender)
                .environment(\.meetingNotesEditorRender, meetingNotesEditorRender)
                .environment(\.meetingManualNotesEditorRender, meetingManualNotesEditorRender)
                .environment(\.settingsActionsRenderOpen, settingsActionsOpen)
                .environment(\.settingsMeetingsJumpRender, settingsMeetingsJump)
                .environment(\.settingsFormRenderLoading, settingsFormLoading)
                .environment(\.settingsCalendarRenderState, calendarRender)
        )
    }

    /// The fixture day as the Meetings list sees it: half an hour after the base moment, with
    /// the morning's two meetings done and the launch standup recording.
    func showToday() {
        todayNow = SampleLibrary.base.addingTimeInterval(1_800)
        show(.meetings)
    }

    /// The Today band for what macOS allows, with no event left today.
    func showCalendarAccess(_ status: EKAuthorizationStatus, tomorrow: Bool = false) {
        showToday()
        controller.updateConfig { $0.onboardingUseCase = OnboardingUseCase.meetings.rawValue }
        appState.calendarAccess = CalendarAccessSnapshot(status: status, accountReadable: false)
        guard tomorrow else { return }
        let start = Calendar.current.startOfDay(for: SampleLibrary.base).addingTimeInterval(86_400 + 9.5 * 3_600)
        appState.laterCalendarEvents = [
            UnifiedCalendarEvent(id: "fixture-tomorrow", title: "Quillet weekly sync", startDate: start,
                                 endDate: start.addingTimeInterval(1_800), isAllDay: false, source: .eventKit,
                                 meetingURL: URL(string: "https://meet.example.com/abc-defg-hij")),
        ]
    }

    /// The Today band with a recording, a processing meeting, a finished one and `events` coming up.
    func showLiveDay(events: Int = 3, folded: Bool = false) {
        showToday()
        seedTodayEvents(events)
        appState.isMeetingRecording = true
        liveCaptureMode(.call)
        controller.updateConfig { $0.meetingsTodayFolded = folded }
    }

    /// The Meeting Now overlay states from invented fixtures: before its start, after its start
    /// and an event without a link, each with a frozen moment so the countdown reads the same.
    func showMeetingNowOverlay(started: Bool, noLink: Bool = false, secondsAhead: TimeInterval = 42, themeID: String? = nil) {
        let now = SampleLibrary.base
        todayNow = now
        overlayThemeID = themeID
        show(.meetings)
        let start = started ? now.addingTimeInterval(-120) : now.addingTimeInterval(secondsAhead)
        let attendees = SampleLibrary.people.compactMap { name in
            CalendarAttendee(identifier: "fixture-\(name)", displayName: name, emailAddress: nil)
        }
        let event = UnifiedCalendarEvent(
            id: "fixture-meeting-now",
            title: SampleLibrary.meetingTitles[1],
            startDate: start,
            endDate: start.addingTimeInterval(1_800),
            isAllDay: false,
            source: .eventKit,
            meetingURL: noLink ? nil : URL(string: "https://meet.google.com/abc-defg-hij"),
            attendees: attendees
        )
        guard let candidate = MeetingNowLogic.candidate(
            events: [event],
            now: now,
            leadTime: MeetingNowLeadTime.oneMinute.seconds
        ) else {
            Issue.record("fixture meeting is not due")
            return
        }
        appState.meetingNowOverlay = candidate
    }

    /// Calendar events later on the drawn day, counted from the fixture's now.
    func seedTodayEvents(_ count: Int = 3) {
        let now = todayNow ?? SampleLibrary.base
        let titles = ["Quillet weekly sync", "Brennix Labs intro call", "Telodo planning review"]
        appState.upcomingCalendarEvents = (0..<count).map { index in
            let title = titles[index % titles.count]
            let start = now.addingTimeInterval(Double(index) * (count > 3 ? 1_800 : 4_500) + 2_700)
            return UnifiedCalendarEvent(
                id: "fixture-today-\(index)",
                title: title,
                startDate: start,
                endDate: start.addingTimeInterval(1_800),
                isAllDay: false,
                source: .eventKit,
                meetingURL: URL(string: "https://meet.example.com/abc-defg-\(index)")
            )
        }
    }

    /// Seeds the shared widget store with a board of the given kinds for one picture, keeping the
    /// store's own boards to put back on reset. The looks set each tile's options in order, and
    /// the board is laid out on the editor's design page, as the editor fits it on appear.
    func seedWidgets(_ kinds: [WidgetSpot.Kind], looks: [String?] = [], screen: WidgetScreen = .widgets) {
        if seededWidgetsOriginal == nil { seededWidgetsOriginal = MyWidgets.shared.stored }
        let suite = UserDefaults(suiteName: "widgets-render-\(UUID().uuidString)") ?? .standard
        let store = MyWidgets(defaults: suite)
        let session = WidgetEditSession(store: store, screen: screen)
        session.fit(to: WidgetEditorModel.defaultPage)
        for kind in kinds { session.add(kind) }
        for (index, look) in looks.enumerated() {
            session.update(index) { spot in
                spot.options = look.map { WidgetOptions(style: $0) } ?? WidgetOptions(metrics: ["cpu", "memory", "network"])
            }
        }
        session.save()
        MyWidgets.shared.replace(store.stored)
    }

    /// Adds one invented meeting on the shown day with its status, and tracks it so reset
    /// deletes it again before the next picture.
    @discardableResult
    func seedTodayMeeting(_ title: String, start: Date, minutes: Double = 25, status: MeetingStatus = .completed) -> Int64 {
        guard let id = try? store.insertMeeting(
            title: title,
            calendarEventID: nil,
            startTime: start,
            endTime: start.addingTimeInterval(minutes * 60),
            rawTranscript: "",
            formattedNotes: status == .noteOnly ? "" : SampleLibrary.notes,
            micAudioPath: nil,
            systemAudioPath: nil,
            savedRecordingPath: nil,
            folderID: nil
        ) else { return 0 }
        if status != .completed {
            try? store.updateMeetingStatus(id: id, status: status)
        }
        seededTodayMeetingIDs.append(id)
        controller.syncAppState()
        return id
    }

    /// A day two days after the fixture day with only the invented finished meetings given, so
    /// no seeded meeting or recording carries over, and one event the next morning for the next
    /// line.
    func showFinishedDay(_ meetings: [(title: String, minutesAgo: Double, minutes: Double, status: MeetingStatus)]) {
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: SampleLibrary.base.addingTimeInterval(2 * 86_400))
        let now = day.addingTimeInterval(15 * 3_600)
        todayNow = now
        show(.meetings)
        let nextDay = calendar.date(byAdding: .day, value: 1, to: day) ?? day.addingTimeInterval(86_400)
        let tomorrow = nextDay.addingTimeInterval(9.5 * 3_600)
        appState.upcomingCalendarEvents = [
            UnifiedCalendarEvent(
                id: "fixture-tomorrow",
                title: "Quillet weekly sync",
                startDate: tomorrow,
                endDate: tomorrow.addingTimeInterval(1_800),
                isAllDay: false,
                source: .eventKit,
                meetingURL: URL(string: "https://meet.example.com/abc-defg-hij")
            ),
        ]
        for entry in meetings {
            seedTodayMeeting(entry.title, start: now.addingTimeInterval(-entry.minutesAgo * 60),
                             minutes: entry.minutes, status: entry.status)
        }
    }

    /// A day with nothing on it, three days after the fixture meetings, and one event the next morning.
    func showQuietDay() {
        let now = SampleLibrary.base.addingTimeInterval(3 * 86_400)
        todayNow = now
        show(.meetings)
        let tomorrow = Calendar.current.startOfDay(for: now).addingTimeInterval(86_400 + 9.5 * 3_600)
        appState.upcomingCalendarEvents = [
            UnifiedCalendarEvent(
                id: "fixture-tomorrow",
                title: "Quillet weekly sync",
                startDate: tomorrow,
                endDate: tomorrow.addingTimeInterval(1_800),
                isAllDay: false,
                source: .eventKit,
                meetingURL: URL(string: "https://meet.example.com/abc-defg-hij")
            ),
        ]
    }

    /// The Meetings list scoped to the fixture folder, which holds one of today's meetings.
    func showFolder() {
        guard let folderID = appState.folders.first?.id else { return }
        controller.moveMeeting(id: openMeetingID, toFolder: folderID)
        // The fixture files the meeting, so its result card is not part of the picture.
        appState.filingNotice = nil
        movedOpenMeeting = true
        controller.showMeetingsHome(folderID: folderID)
    }

    /// Seeds the invented folders and meetings the folder browser pictures draw, on the fixture
    /// day: recent meetings across the last eight weeks in every folder, an empty folder and a
    /// subfolder, with invented participants. Removed again by reset.
    func seedFolderBrowser() {
        let now = SampleLibrary.base.addingTimeInterval(1_800)
        let top = ["Product launch", "Design reviews", "Hiring", "Archive"]
        for name in top where !appState.folders.contains(where: { $0.name == name && $0.parentID == nil }) {
            if let id = try? store.createFolder(name: name) { browserSeededFolderIDs.append(id) }
        }
        controller.syncAppState()
        let clientID = appState.folders.first { $0.name == SampleLibrary.clientFolderName }?.id
        var workshopID: Int64? = appState.folders.first { $0.name == "Workshops" }?.id
        if workshopID == nil, let clientID, let id = try? store.createFolder(name: "Workshops", parentID: clientID) {
            browserSeededFolderIDs.append(id)
            workshopID = id
        }
        let folder = { (name: String) -> Int64? in self.appState.folders.first { $0.name == name }?.id }
        let people = SampleLibrary.folderBrowserPeople
        func seed(_ title: String, minutesAgo: Double, minutes: Double, folderID: Int64?, with peopleCount: Int) {
            let start = now.addingTimeInterval(-minutesAgo * 60)
            guard let id = try? store.insertMeeting(
                title: title, calendarEventID: nil, startTime: start,
                endTime: start.addingTimeInterval(minutes * 60), rawTranscript: "",
                formattedNotes: "## Summary\nDiscussed the launch checklist and next steps.\n\n## Action items\n- [ ] Send the notes.",
                micAudioPath: nil, systemAudioPath: nil, folderID: folderID) else { return }
            browserSeededMeetingIDs.append(id)
            for index in 0..<peopleCount {
                try? store.attachMeetingParticipant(meetingID: id, participant: MeetingParticipantDraft(
                    participantIdentifier: "fixture-browser-\(index)", displayName: people[index % people.count]))
            }
        }
        let day = 1_440.0
        for offset in [0, 1, 3, 8, 11, 19, 32, 45] {
            seed("Example review", minutesAgo: day * Double(offset) + 35, minutes: 32, folderID: workshopID, with: 4)
        }
        let launch = [
            ("Launch readiness review", 60.0, 55.0, 5), ("Pricing follow-up", day * 2, 40.0, 4),
            ("Roadmap review", day * 4, 25.0, 5), ("Partner launch sync", day * 8, 48.0, 3),
            ("Messaging workshop", day * 14, 30.0, 4), ("Beta feedback round", day * 21, 20.0, 3),
            ("Launch checklist", day * 29, 35.0, 4), ("Positioning review", day * 43, 45.0, 2),
        ]
        for (title, ago, minutes, count) in launch {
            seed(title, minutesAgo: ago, minutes: minutes, folderID: folder("Product launch"), with: count)
        }
        let reviews = [
            ("Settings design crit", day, 35.0, 3), ("Onboarding review", day * 4, 20.0, 4),
            ("Notes layout review", day * 11, 50.0, 5), ("Search review", day * 20, 25.0, 3),
            ("Player review", day * 32, 40.0, 2),
        ]
        for (title, ago, minutes, count) in reviews {
            seed(title, minutesAgo: ago, minutes: minutes, folderID: folder("Design reviews"), with: count)
        }
        let hiring = [("Hiring sync", day * 6, 30.0, 3), ("Portfolio review", day * 18, 45.0, 4), ("Interview debrief", day * 39, 20.0, 3)]
        for (title, ago, minutes, count) in hiring {
            seed(title, minutesAgo: ago, minutes: minutes, folderID: folder("Hiring"), with: count)
        }
        let client = [("Client kickoff follow-up", day * 3, 35.0, 4), ("Client pricing call", day * 12, 25.0, 3)]
        for (title, ago, minutes, count) in client {
            seed(title, minutesAgo: ago, minutes: minutes, folderID: clientID, with: count)
        }
        let workshops = [("Workshop planning", day * 2, 40.0, 4), ("Workshop retro", day * 16, 30.0, 3)]
        for (title, ago, minutes, count) in workshops {
            seed(title, minutesAgo: ago, minutes: minutes, folderID: workshopID, with: count)
        }
        controller.syncAppState()
    }

    /// Folder mode for the folder browser pictures: the seeded tree, the chosen view, and
    /// optionally a browsed folder, selection, expanded folders and search.
    func showFolderBrowser(_ mode: FolderBrowserViewMode? = nil, folder: String? = nil,
                           selection: FolderBrowserItem? = nil, expanded: Set<Int64>? = nil,
                           query: String? = nil) {
        todayNow = SampleLibrary.base.addingTimeInterval(1_800)
        seedFolderBrowser()
        browserRender = MeetingsFolderBrowserRenderState(view: mode, selection: selection, expanded: expanded, query: query)
        if let folder {
            if folder == "Unfiled" {
                controller.openFolderBrowser(.unfiled)
            } else if let id = appState.folders.first(where: { $0.name == folder })?.id {
                controller.openFolderBrowser(.folder(id))
            }
        } else {
            controller.openFolderBrowser(.library)
        }
        show(.meetings)
    }

    /// The id of a meeting the folder browser seed added, by title.
    func browserMeetingID(_ title: String) -> Int64? {
        appState.folderBrowserMeetings.first { $0.title == title }?.id
    }

    /// The id of a folder by name.
    func folderID(_ name: String) -> Int64? {
        appState.folders.first { $0.name == name }?.id
    }

    /// The Meetings list grouped by folder: a nested folder under the fixture folder holds one of
    /// its meetings, so the grouped list shows a full path header above Unfiled. `deepPath` moves
    /// that meeting one level further down, so its header runs three folders long.
    func showGroupedByFolder(deepPath: Bool = false) {
        controller.syncAppState()
        if groupingChildFolderID == nil, let parent = appState.folders.first,
           let child = try? store.createFolder(name: "Workshops", parentID: parent.id),
           let meeting = appState.meetingRows.first(where: { $0.folderID == parent.id }) {
            groupingChildFolderID = child
            groupingMovedMeetingID = meeting.id
            groupingMovedMeetingParentID = parent.id
            try? store.moveMeeting(id: meeting.id, toFolder: child)
            controller.syncAppState()
        }
        if deepPath, groupingGrandchildFolderID == nil, let child = groupingChildFolderID,
           let moved = groupingMovedMeetingID,
           let grandchild = try? store.createFolder(name: "Quarterly partner workshops", parentID: child) {
            groupingGrandchildFolderID = grandchild
            try? store.moveMeeting(id: moved, toFolder: grandchild)
            controller.syncAppState()
        }
        showToday()
    }

    /// The sample recording as the controller publishes it: the flag, the meeting being captured
    /// and a fixed clock, so the sidebar and the page both show the live meeting.
    func startLiveCapture() {
        appState.isMeetingRecording = true
        appState.activeMeetingCaptureID = recordingMeetingID
        meetingRecordingElapsedText = "21:09"
    }

    /// The recorded time a live shot publishes: it starts at the open meeting's own start and
    /// holds at the bar's pinned elapsed text. A held reading answers the same seconds at every
    /// moment, so the running line of the live transcript reads the bar's clock and two runs of
    /// the shot give equal bytes, wherever the render happens.
    func seedMeetingRecordedTime() {
        let id = appState.selectedMeetingID ?? recordingMeetingID
        guard let start = meeting(id).flatMap({ MeetingBrowserLogic.parseDate($0.startTime) }) else { return }
        var recorded = MeetingRecordedTime(startedAt: start)
        recorded.setPaused(true, at: start.addingTimeInterval(Self.elapsedSeconds(meetingRecordingElapsedText)))
        appState.meetingRecordedTime = recorded
    }

    /// The seconds a pinned elapsed text names, "21:09" or "1:02:09", and the board's 21:09 when
    /// the shot pins none.
    private static func elapsedSeconds(_ text: String?) -> TimeInterval {
        guard let text else { return 1_269 }
        let parts = text.split(separator: ":").compactMap { Double($0) }
        guard !parts.isEmpty, parts.count <= 3 else { return 1_269 }
        // Fold from the largest field, so "21:09" is 21 minutes and 9 seconds and not 9 hours.
        return parts.reduce(0.0) { $0 * 60 + $1 }
    }

    /// Replaces the recording meeting's manual notes for one shot; reset puts the sample's own
    /// notes back, so no later picture reads the replacement.
    func replaceRecordingManualNotes(_ notes: String) {
        try? store.updateMeetingManualNotes(id: recordingMeetingID, manualNotes: notes)
        replacedRecordingManualNotes = true
        controller.syncAppState()
    }

    /// A stopped meeting whose transcript is still being made.
    func openProcessing(_ id: Int64) {
        open(meeting: id)
        appState.meetingProcessingStageByMeeting[id] = .transcribingAudio
    }

    /// A meeting that is asked for while macOS still shows its question. Nothing is recorded.
    func startWaiting() {
        open(meeting: recordingMeetingID)
        appState.isMeetingStarting = true
        appState.meetingStartStatus = MeetingStartCopy.startQuestion
        liveCaptureMode(.call)
    }

    /// A start that failed: on the meeting it kept, or on the Meetings page when it kept none.
    func failStart(keepingMeeting: Bool) {
        let id = keepingMeeting ? recordingMeetingID : nil
        try? store.updateMeetingStatus(id: recordingMeetingID, status: keepingMeeting ? .failed : .completed)
        endedRecordingMeeting = true
        controller.syncAppState()
        if let id { open(meeting: id) } else { showToday() }
        appState.meetingStartFailure = MeetingStartFailure(
            meetingID: id, cause: MeetingStartCopy.cause(of: MeetingCaptureLifecycle.StartError.timedOut))
    }

    /// A meeting in progress, with a live transcript from both sides of the call.
    func startRecording() {
        open(meeting: recordingMeetingID)
        startLiveCapture()
        appState.liveMeetingTranscriptOwnerID = recordingMeetingID
        appState.liveMeetingTranscript = SampleLibrary.liveTranscript
        appState.liveMeetingPartialOthers = "And the release note goes out"
        // Every live meeting has its models settled at the start, so its page always names them.
        appState.meetingModels.active = .init(meetingID: recordingMeetingID, final: .local(.parakeetUnified),
                                              live: .backend(.parakeetRealtimeEOU))
        // Every live meeting records in a mode; the call is what a linked event starts in.
        liveCaptureMode(.call)
    }

    /// Publishes a live capture mode for the recording meeting, as the controller does once its
    /// session runs; `refused` stages a switch the engine turned down.
    func liveCaptureMode(_ mode: MeetingCaptureMode, refused: MeetingCaptureMode? = nil) {
        appState.activeMeetingCaptureMode = mode
        appState.activeMeetingCaptureID = recordingMeetingID
        var state = MeetingCaptureModeSwitchState()
        if let refused, state.request(refused, active: mode) { state.finish(applied: false) }
        appState.meetingCaptureModeSwitch = state
    }

    /// The recording meeting's microphone delivers silence while the call is heard.
    func warnSilentMicrophone() {
        appState.activeMeetingAudioWarning = ActiveMeetingAudioWarning(
            meetingID: recordingMeetingID, message: MeetingMicHealthState.micAllZeroWhileSystemActive.userMessage!)
    }

    /// Opens the fifth seeded meeting, which no other shot opens, with a stored ledger of one
    /// switch from the call to the room.
    func openStoredCaptureModeMeeting() {
        guard let id = appState.meetingRows.first(where: { $0.title == SampleLibrary.meetingTitles[4] })?.id else { return }
        let segments = [MeetingCaptureModeSegment(mode: .call, start: 0, end: 720),
                        MeetingCaptureModeSegment(mode: .inPerson, start: 720, end: 2_700)]
        try? store.updateMeetingCaptureTrace(id: id, captureMode: .call,
                                             captureModeSegments: MeetingCaptureModeTrace.jsonString(segments))
        controller.syncAppState()
        open(meeting: id)
    }

    /// The floating live transcript at its own size, with a live mode and the transcript lines.
    static func floatingPanel(mode: MeetingCaptureMode, notice: String? = nil, models: FloatingMeetingModels? = nil) -> some View {
        let model = FloatingMeetingTranscriptModel()
        model.models = { models }
        model.isPresented = true
        model.captureMode = MeetingCaptureModePresentation(mode: mode, notice: notice)
        // The panel reads the running clock from its timeline, so the partial line stands at a
        // recorded time instead of the render clock. The recorded time holds still from the pause
        // on, so every run draws the same time.
        let start = SampleLibrary.base
        var recorded = MeetingRecordedTime(startedAt: start)
        recorded.setPaused(true, at: start.addingTimeInterval(1_458))
        model.timeline = { LiveTranscriptTimeline(meetingStart: start, recorded: recorded) }
        model.update(transcript: SampleLibrary.liveTranscript, partialYou: "", partialOthers: "And the release note goes out")
        return FloatingMeetingTranscriptPanelView(model: model, usesNotchBackground: false, onHoverChanged: { _ in },
                                                  onOpenNotes: {}, onDismiss: {}, onTogglePause: {},
                                                  onSetCaptureMode: { _ in })
    }

    /// Lists a recording without text with the meeting that has a player, and opens it.
    func openMeetingWithUntranscribedPart() {
        let part = FileManager.default.temporaryDirectory.appendingPathComponent("untranscribed-part.m4a")
        try? Data("audio".utf8).write(to: part)
        // The part chip reads the file's own creation date, so each part is dated from the meeting
        // it belongs to: the first session at the meeting's start, the resumed one at its place
        // after the stored length. A file written now would read the render clock over the meeting.
        if let meeting = meeting(playerMeetingID),
           let start = MeetingBrowserLogic.parseDate(meeting.startTime) {
            if let saved = meeting.savedRecordingPath {
                try? FileManager.default.setAttributes([.creationDate: start], ofItemAtPath: saved)
            }
            try? FileManager.default.setAttributes(
                [.creationDate: start.addingTimeInterval(meeting.durationSeconds)], ofItemAtPath: part.path)
        }
        try? store.addSessionRecording(meetingID: playerMeetingID, path: part.path)
        untranscribedPart = part
        open(meeting: playerMeetingID)
    }

    /// Pins the player to the length the open meeting stores, so the date line and the player
    /// read one value instead of the date line reading the stored length and the player the file's.
    func pinPlayerToStoredLength() {
        guard let id = appState.selectedMeetingID,
              let meeting = meeting(id) else { return }
        meetingPlayerPreview = MeetingPlayerRenderPreview(duration: meeting.durationSeconds, currentTime: 0, rate: 1,
                                                          isPlaying: false, peaks: SampleLibrary.waveformPeaks)
    }

    /// Marks the second seeded meeting failed, so the column beside the open meeting shows a
    /// failed row next to the live and processing ones.
    func failSecondMeeting() {
        guard let id = appState.meetingRows.first(where: { $0.title == SampleLibrary.meetingTitles[1] })?.id else { return }
        try? store.updateMeetingStatus(id: id, status: .failed)
        failedMeetingID = id
        controller.syncAppState()
    }

    // MARK: - APPROVED MEETING PAGE FIXTURES

    static let boardNotes = """
    00:00 Partner feedback
    03:45 Friday rollout
    08:24 Export fallback
    14:10 Dictionary import
    20:36 Feedback window
    26:52 Owners and next steps

    ## Summary
    Six design partners will try the Quillet beta on Friday, 10 October. We'll compare two weeks of export tests before opening the beta to more teams.

    ## Decisions
    1. Limit Friday's release to the six partner teams. [03:45](#t=225)
    2. Keep the old exporter available during migration. [08:24](#t=504)
    3. Review partner feedback on 24 October. [20:36](#t=1236)

    ## Action items
    - [ ] Draft the release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
    - [ ] Check dictionary import on a clean Mac @owner(jordan-vale) @due(2025-10-10) [09:12](#t=552)
    - [ ] Schedule the feedback review @owner(sam-ortega) @due(2025-10-24) [20:51](#t=1251)
    - [x] Confirm the six partner teams @owner(riley-park) @due(2025-10-08) [03:45](#t=225)
    """

    static let decisionsAndTasksNotes = """
    00:00 Partner feedback
    03:45 Friday rollout
    08:24 Export fallback
    14:10 Dictionary import
    20:36 Feedback window
    26:52 Owners and next steps

    ## Decisions
    1. Limit Friday's release to the six partner teams. [03:45](#t=225)
    2. Keep the old exporter available during migration. [08:24](#t=504)
    3. Review partner feedback on 24 October. [20:36](#t=1236)

    ## Action items
    - [ ] Draft the release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
    - [ ] Check dictionary import on a clean Mac @owner(jordan-vale) @due(2025-10-10) [09:12](#t=552)
    - [ ] Schedule the feedback review @owner(sam-ortega) @due(2025-10-24) [20:51](#t=1251)
    - [x] Confirm the six partner teams @owner(riley-park) @due(2025-10-08) [03:45](#t=225)
    """

    static let blockBoardNotes = """
    00:00 Partner feedback
    03:45 Friday rollout
    08:24 Export fallback
    14:10 Dictionary import
    20:36 Feedback window
    26:52 Owners and next steps

    ## Decisions
    1. Limit Friday's release to the six partner teams. [03:45](#t=225)
    2. Keep the old exporter available during migration. [08:24](#t=504)
    3. Review partner feedback on 24 October. [20:36](#t=1236)

    ## Action items
    - [ ] Draft the release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
    - [ ] Check dictionary import on a clean Mac @owner(jordan-vale) @due(2025-10-10) [09:12](#t=552)
    - [ ] Schedule the feedback review @owner(sam-ortega) @due(2025-10-24) [20:51](#t=1251)
    - [x] Confirm the six partner teams @owner(riley-park) @due(2025-10-08) [03:45](#t=225)

    ## Open questions
    Which partner can send a project to the review?
    """

    static let groupedBoardNotes = """
    00:00 Partner feedback
    03:45 Friday rollout
    08:24 Export fallback
    14:10 Dictionary import
    20:36 Feedback window
    26:52 Owners and next steps

    ## Action items
    - [ ] Draft the release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
    - [ ] Attach a sample export @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
    - [ ] Check dictionary import on a clean Mac @owner(jordan-vale) @due(2025-10-10) [09:12](#t=552)
    - [ ] Test both exporters with the workshop file @owner(jordan-vale) @due(2025-10-10) [08:56](#t=536)
    - [x] Confirm the six partner teams @owner(riley-park) @due(2025-10-08) [03:45](#t=225)
    - [ ] Send beta invitations @owner(riley-park) @due(2025-10-10) [26:52](#t=1612)
    """

    static let slashBoardNotes = """
    00:00 Partner feedback
    03:45 Friday rollout
    08:24 Export fallback
    14:10 Dictionary import
    20:36 Feedback window
    26:52 Owners and next steps

    ## Summary

    /

    ## Decisions
    1. Limit Friday's release to the six partner teams. [03:45](#t=225)
    2. Keep the old exporter available during migration. [08:24](#t=504)
    3. Review partner feedback on 24 October. [20:36](#t=1236)

    ## Action items
    - [ ] Draft the release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
    - [ ] Check dictionary import on a clean Mac @owner(jordan-vale) @due(2025-10-10) [09:12](#t=552)
    - [ ] Schedule the feedback review @owner(sam-ortega) @due(2025-10-24) [20:51](#t=1251)
    - [x] Confirm the six partner teams @owner(riley-park) @due(2025-10-08) [03:45](#t=225)
    """

    static let boardTranscript = """
    [07:38] Avery Quinn: What happens if someone needs to get a file out halfway through the migration?
    [07:51] Riley Park: Two of the teams still use the old format every day. They need a way back if the new one drops a column.
    [08:09] Sam Ortega: Could we leave both exporter options in the File menu for now?
    [08:24] Jordan Vale: Let's keep the old exporter available until the migration is done. We can make the new one the default on Friday.
    [08:41] Avery Quinn: Okay. I'll put both exporter paths in the release note, with a sample file so they can compare the results.
    [08:56] Riley Park: Can we use the workshop file? It's the one with the custom dictionary and all the accented names.
    [09:12] Jordan Vale: Yes, I have a clean Mac here. I'll try the exporter on that first.
    """

    /// The board transcript as a capture stores it: numbered voices, whose names come from the
    /// confirmed speakers of the meeting.
    static var boardVoicesTranscript: String {
        boardPeople.enumerated().reduce(boardTranscript) { text, person in
            text.replacingOccurrences(of: "\(person.element.name):", with: "Speaker \(person.offset + 1):")
        }
    }

    static let boardRecordingNotes = """
    ## Friday rollout
    Start with the six design partners Riley confirmed. Keep the public release date open.

    08:24 Export fallback
    Keep both options in the File menu until migration is done. Make the new exporter the default.

    ## Before we send invites
    - [ ] Avery to add a sample file to the release note
    - [ ] Jordan to test import on a clean Mac

    20:36 Partner feedback
    Ask for one real project from each team
    """

    static let boardProcessingNotes = """
    ## Friday rollout
    Start with the six design partners Riley confirmed. Keep the public release date open.

    08:24 Export fallback
    Keep both options in the File menu until migration is done. Make the new exporter the default.

    ## Before we send invites
    - [ ] Avery to add a sample file to the release note
    - [ ] Jordan to test import on a clean Mac
    - [ ] Sam to book the 24 October review

    20:36 Partner feedback
    Collect one real project from each team and compare both exports on 24 October.
    """

    static let boardLiveTranscript = """
    [19:42] Sam Ortega: If we only ask whether it worked, everyone is going to say yes. What do we actually want to see?
    [19:56] Avery Quinn: I would like to know if they can use it for the work they do every Friday, without fixing the file by hand.
    [20:12] Jordan Vale: Right. A blank sample will pass every time. We need the odd cases, like that workshop file.
    [20:36] Riley Park: How about two weeks with the beta? We could sit down on the twenty-fourth and look at the results.
    [20:51] Sam Ortega: That gives each team two full Fridays. I can put a review on the calendar.
    """

    static let boardPartialLine = "Let's ask each team for one real project and then we can compare"

    static let boardPeople: [(name: String, seconds: Double)] = [
        ("Avery Quinn", 642), ("Jordan Vale", 500), ("Riley Park", 378), ("Sam Ortega", 256),
    ]

    private func boardDate(hour: Int, minute: Int = 0, day: Int = 9, month: Int = 10, year: Int = 2025) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        components.minute = minute
        return Calendar.current.date(from: components) ?? Date(timeIntervalSince1970: 1_759_993_800)
    }

    private func createBoardFolder(_ name: String, parentID: Int64? = nil) throws -> Int64 {
        if let existing = appState.folders.first(where: { $0.name == name && $0.parentID == parentID }) {
            return existing.id
        }
        let id = try store.createFolder(name: name, parentID: parentID)
        boardFolderIDs.append(id)
        controller.syncAppState()
        return id
    }

    private func attachBoardPeople(to meetingID: Int64, names: [String] = Fixture.boardPeople.map(\.name)) throws {
        for (index, name) in names.enumerated() {
            // The library's calendar person keeps the calendar address here. A Contacts identity
            // would stay on that person after the shot and change every later People picture.
            let identifier = name == SampleLibrary.people[1]
                ? "email:jordan.vale@example.com"
                : "contact:board-" + name.lowercased().replacingOccurrences(of: " ", with: "-")
            func exactMatch() throws -> MeetingParticipantDraft? {
                try store.searchMeetingPeople(query: name).first {
                    $0.displayName.localizedCaseInsensitiveCompare(name) == .orderedSame
                }
            }
            let existing = try exactMatch()
            let participant = MeetingParticipantDraft(participantIdentifier: identifier, displayName: name,
                                                       personID: existing?.personID)
            try store.attachMeetingParticipant(meetingID: meetingID, participant: participant)
            let resolvedPersonID: String?
            if let existingPersonID = existing?.personID {
                resolvedPersonID = existingPersonID
            } else {
                resolvedPersonID = try exactMatch()?.personID
            }
            guard let personID = resolvedPersonID else { continue }
            let label = "Speaker \(index + 1)"
            let seconds = Self.boardPeople.first { $0.name == name }?.seconds ?? 120
            _ = try store.insertSpeakerVoiceprints([
                SpeakerVoiceprint(
                    meetingID: meetingID, route: .system, speakerLabel: label, speakerKey: "system:\(index + 1)",
                    embedding: [Float](repeating: 0.2 + Float(index) * 0.05, count: SpeakerVoiceprintModel.dimension),
                    modelKey: SpeakerVoiceprintModel.currentKey, speechSeconds: seconds,
                    sampleStart: 1, sampleEnd: 9
                )
            ])
            try store.confirmSpeaker(meetingID: meetingID, route: .system, label: label, personID: personID)
        }
    }

    private func insertBoardMeeting(title: String, notes: String, transcript: String, day: Int, hour: Int,
                                    minutes: Double, folderID: Int64?) throws -> Int64 {
        let start = boardDate(hour: hour, day: day)
        let id = try store.insertMeeting(
            title: title, calendarEventID: nil, startTime: start,
            endTime: start.addingTimeInterval(minutes * 60),
            rawTranscript: transcript, formattedNotes: notes,
            micAudioPath: nil, systemAudioPath: nil, savedRecordingPath: nil, folderID: folderID
        )
        boardMeetingIDs.append(id)
        try attachBoardPeople(to: id)
        return id
    }

    /// The folders and sibling meetings shared by every approved board picture, so the sidebar
    /// count, folder chip and In folder rows carry the same invented library.
    private func seedBoardLibrary() throws -> Int64 {
        let product = try createBoardFolder("Product launch")
        let design = try createBoardFolder("Design reviews")
        let hiring = try createBoardFolder("Hiring")
        let archive = try createBoardFolder("Archive")
        let clientID: Int64
        if let existing = appState.folders.first(where: { $0.name == SampleLibrary.clientFolderName })?.id {
            clientID = existing
        } else {
            clientID = try createBoardFolder(SampleLibrary.clientFolderName)
        }
        let workshops = try createBoardFolder("Workshops", parentID: clientID)

        _ = try insertBoardMeeting(title: "Quillet partner check-in", notes: "", transcript: "",
                                   day: 7, hour: 10, minutes: 24, folderID: product)
        _ = try insertBoardMeeting(title: "Beta readiness review", notes: "", transcript: "",
                                   day: 3, hour: 10, minutes: 41, folderID: product)
        for index in 0..<9 {
            _ = try insertBoardMeeting(title: "Launch check-in \(index + 1)", notes: "", transcript: "",
                                       day: 1 + index % 2, hour: 9, minutes: 25, folderID: product)
        }
        for index in 0..<8 {
            _ = try insertBoardMeeting(title: "Design review \(index + 1)", notes: "", transcript: "",
                                       day: 1 + index, hour: 11, minutes: 25, folderID: design)
        }
        for index in 0..<6 {
            _ = try insertBoardMeeting(title: "Workshop \(index + 1)", notes: "", transcript: "",
                                       day: 2 + index, hour: 14, minutes: 25, folderID: workshops)
        }
        _ = try insertBoardMeeting(title: "Hiring sync", notes: "", transcript: "",
                                   day: 4, hour: 15, minutes: 25, folderID: hiring)
        _ = try insertBoardMeeting(title: "Archive review", notes: "", transcript: "",
                                   day: 5, hour: 16, minutes: 25, folderID: archive)
        return product
    }

    /// Seeds the approved Quillet board folder, meeting, people, transcript, notes, chapters and
    /// sibling rows, then opens the meeting.
    @discardableResult
    func prepareBoardNotesMeeting(open shouldOpen: Bool = true, notes: String? = nil,
                                  transcript: String = Fixture.boardTranscript) throws -> Int64 {
        let product = try seedBoardLibrary()

        let start = boardDate(hour: 10, minute: 23, day: 9)
        let meetingID = try store.insertMeeting(
            title: "Quillet beta review", calendarEventID: nil, startTime: start,
            endTime: start.addingTimeInterval(1_920),
            rawTranscript: transcript, formattedNotes: notes ?? Self.boardNotes,
            micAudioPath: nil, systemAudioPath: nil,
            savedRecordingPath: recordingPath, folderID: product
        )
        boardMeetingIDs.append(meetingID)
        try attachBoardPeople(to: meetingID)
        controller.syncAppState()
        if shouldOpen { self.open(meeting: meetingID) }
        return meetingID
    }

    /// Seeds and opens the approved live recording board meeting.
    func prepareBoardRecordingMeeting(notes: String = Fixture.boardRecordingNotes) throws {
        let product = try seedBoardLibrary()
        let start = boardDate(hour: 10, minute: 23, day: 9)
        let meetingID = try store.insertMeeting(
            title: "Quillet beta review", calendarEventID: nil, startTime: start, endTime: start,
            rawTranscript: "", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil, folderID: product
        )
        boardMeetingIDs.append(meetingID)
        try store.updateMeetingStatus(id: meetingID, status: .recording)
        try store.updateMeetingManualNotes(id: meetingID, manualNotes: notes)
        try attachBoardPeople(to: meetingID)
        controller.syncAppState()
        open(meeting: meetingID)
        appState.isMeetingRecording = true
        appState.isMeetingRecordingPaused = false
        appState.liveMeetingTranscriptOwnerID = meetingID
        appState.liveMeetingTranscript = Self.boardLiveTranscript
        appState.liveMeetingPartialYou = ""
        appState.liveMeetingPartialOthers = Self.boardPartialLine
        appState.meetingModels.active = .init(meetingID: meetingID, final: .local(.parakeetUnified),
                                              live: .backend(.parakeetRealtimeEOU))
        appState.activeMeetingCaptureMode = .call
        appState.activeMeetingCaptureID = meetingID
        appState.meetingCaptureModeSwitch = MeetingCaptureModeSwitchState()
        meetingRecordingElapsedText = "21:09"
    }

    /// Seeds and opens the approved processing board meeting.
    func prepareBoardProcessingMeeting() throws {
        let product = try seedBoardLibrary()
        let start = boardDate(hour: 10, minute: 23, day: 9)
        let meetingID = try store.insertMeeting(
            title: "Quillet beta review", calendarEventID: nil, startTime: start,
            endTime: start.addingTimeInterval(1_920),
            rawTranscript: "", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil, folderID: product
        )
        boardMeetingIDs.append(meetingID)
        try store.updateMeetingStatus(id: meetingID, status: .processing)
        try store.updateMeetingManualNotes(id: meetingID, manualNotes: Self.boardProcessingNotes)
        try attachBoardPeople(to: meetingID)
        controller.syncAppState()
        openProcessing(meetingID)
    }

    func meeting(_ id: Int64) -> MeetingRecord? {
        appState.meetingRows.first { $0.id == id } ?? (try? store.meeting(id: id))
    }
}

// MARK: - 3. CAPTURE
@MainActor
enum Capture {
    /// Draws until two whole renders in a row give the same picture, at most five renders. A view
    /// that keeps moving, such as a live waveform, returns its last render marked as moving.
    static func stable(
        _ content: AnyView,
        size: NSSize?,
        fitWidth: CGFloat,
        density: Int = 1,
        inVeilPanel: Bool = false,
        paintsBackground: Bool = true,
        afterLayout: ((NSWindow) -> Void)? = nil,
        endScroll: ((NSWindow) -> Void)? = nil,
        measuresFullHeight: Bool = false
    ) async -> (picture: NSBitmapImageRep?, stable: Bool) {
        var last: NSBitmapImageRep?
        for _ in 0..<5 {
            guard let next = await render(content, size: size, fitWidth: fitWidth, density: density, inVeilPanel: inVeilPanel, paintsBackground: paintsBackground, afterLayout: afterLayout, endScroll: endScroll, measuresFullHeight: measuresFullHeight) else { continue }
            if let last, pixels(last) == pixels(next) { return (next, true) }
            last = next
        }
        return (last, false)
    }

    /// Hosts the view in a borderless window with the dark appearance and returns a capture
    /// once four captures in a row draw the same pixels, or the last one after about four seconds.
    private static func render(
        _ content: AnyView,
        size: NSSize?,
        fitWidth: CGFloat,
        density: Int = 1,
        inVeilPanel: Bool = false,
        paintsBackground: Bool = true,
        afterLayout: ((NSWindow) -> Void)? = nil,
        endScroll: ((NSWindow) -> Void)? = nil,
        measuresFullHeight: Bool = false
    ) async -> NSBitmapImageRep? {
        _ = NSApplication.shared
        let appearance = NSAppearance(named: .darkAqua)
        let frameSize: NSSize
        if let size {
            frameSize = size
        } else if fitWidth == 0 {
            // A sheet or panel sets its own width, so measure it at its ideal size.
            let probe = NSHostingView(rootView: content.fixedSize())
            probe.appearance = appearance
            let fitting = probe.fittingSize
            frameSize = NSSize(width: max(1, ceil(fitting.width)), height: max(1, ceil(fitting.height)))
        } else {
            // Measure the view at the gallery width first, then host it at that size.
            let probe = NSHostingView(rootView: content.frame(width: fitWidth).fixedSize(horizontal: false, vertical: true))
            probe.appearance = appearance
            let fitting = probe.fittingSize
            frameSize = NSSize(width: fitWidth, height: max(1, ceil(fitting.height)))
        }
        // A fixed frame keeps the hosting view from resizing the window to the view's own size.
        // The canvas paints its ground, so a frame taller than the content leaves no bare strip.
        // A floating surface keeps its own ground, byte for byte at every zoom.
        func sized(_ size: NSSize) -> AnyView {
            let framed = content.frame(width: size.width, height: size.height, alignment: .topLeading)
            return paintsBackground ? AnyView(framed.background(TranscriberTheme.backgroundBase)) : AnyView(framed)
        }
        let bounds = NSRect(origin: .zero, size: frameSize)
        let window: NSWindow
        if inVeilPanel {
            window = MeetingDisplayPanel(frame: bounds, content: sized(frameSize))
        } else {
            window = NSWindow(contentRect: bounds, styleMask: [.borderless], backing: .buffered, defer: false)
            window.contentView = NSHostingView(rootView: sized(frameSize))
        }
        window.appearance = appearance
        guard let host = window.contentView else { return nil }
        host.frame = bounds
        // Keep the offscreen host against the screen's bottom-right so a floating panel clamps
        // inside its bounds and the composite shows the whole menu.
        if let visible = NSScreen.main?.visibleFrame {
            window.setFrameOrigin(NSPoint(x: max(visible.minX, visible.maxX - frameSize.width),
                                          y: visible.minY))
        }
        // A panel lives in a window of its own, so one left open would lie over the next picture.
        defer {
            TranscriberMenuPanelHost.shared.close(notify: false)
            TranscriberCustomPanelHost.shared.close(notify: false)
            window.contentView = nil
        }
        for _ in 0..<15 {
            host.layoutSubtreeIfNeeded()
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(20))
        }
        if measuresFullHeight {
            // The whole form in one picture: the canvas grows until every outermost page scroll
            // view's whole document stands inside it with the page's bottom gutter below the last
            // row, so no declared height cuts the last row at any zoom and both zooms show the
            // same last row followed by the gutter. A lazy stack reports only the rows it has
            // realized, so every pass grows the canvas, scrolls each page scroll view to its end
            // once so the rows below the fold are built, and lays out again. Each pass measures,
            // per outermost scroll view, its whole document plus the room outside its own clip,
            // and the canvas takes the largest: the tallest document never lends its height to
            // another scroll view's room, and a list inside the page scrolls within the page's
            // document instead of setting the canvas. A scroll view whose document fits its clip
            // adds nothing, so a strip that fits never adds the window's room. The loop ends when
            // the measurement stood still twice and the canvas covers it. A canvas that still
            // cuts a document after the last pass is recorded as an issue below. The width stays
            // the form column times the zoom, which the shot's growing canvas already set.
            var height = host.bounds.height
            // The page stands in a frame of its own, so the frame grows with the window. A taller
            // window alone would leave the page cut at its first height.
            func grow(to needed: CGFloat) {
                height = ceil(needed)
                let size = NSSize(width: frameSize.width, height: height)
                window.setContentSize(size)
                host.frame = NSRect(origin: .zero, size: size)
                (host as? NSHostingView<AnyView>)?.rootView = sized(size)
            }
            var measured: CGFloat = 0
            var stillPasses = 0
            for _ in 0..<12 {
                if measured > 0 {
                    let needed = measured + rem(TranscriberPageGrid.gutter)
                    if needed > height + 0.5 { grow(to: needed) }
                }
                for scroll in ScreenCatalog.pageScrolls(in: window) {
                    guard let document = scroll.documentView else { continue }
                    let clip = scroll.contentView
                    let end = max(0, document.frame.height + scroll.contentInsets.bottom - clip.bounds.height)
                    clip.scroll(to: NSPoint(x: clip.bounds.origin.x, y: document.isFlipped ? end : 0))
                    scroll.reflectScrolledClipView(clip)
                }
                for _ in 0..<15 {
                    host.layoutSubtreeIfNeeded()
                    await Task.yield()
                    try? await Task.sleep(for: .milliseconds(20))
                }
                var next: CGFloat = 0
                var anyCut = false
                for scroll in ScreenCatalog.pageScrolls(in: window) {
                    guard ScreenCatalog.isOutermostPageScroll(scroll), let document = scroll.documentView else { continue }
                    let clip = scroll.contentView
                    let reported = document.frame.height + scroll.contentInsets.top + scroll.contentInsets.bottom
                    // Only a scroll view whose document exceeds its clip is cut by the canvas and
                    // asks for room. One that fits keeps its own height and must not add the
                    // window's room to the canvas.
                    guard reported > clip.bounds.height + 0.5 else { continue }
                    anyCut = true
                    let room = host.bounds.height - clip.bounds.height
                    next = max(next, reported + room)
                }
                if anyCut, next > measured + 0.5 {
                    measured = next
                    stillPasses = 0
                } else {
                    stillPasses += 1
                    // A standstill ends the loop only once nothing is cut any more and the canvas
                    // covers what was measured, so a page still loading cannot settle the canvas
                    // short of its last row.
                    if stillPasses >= 2 && !anyCut && measured + rem(TranscriberPageGrid.gutter) <= height + 0.5 { break }
                }
            }
            // Grow once more to the last measured height and return every page scroll view to
            // its top, so the picture shows the whole form from its first row to its last.
            let needed = measured + rem(TranscriberPageGrid.gutter)
            if needed > height + 0.5 { grow(to: needed) }
            for scroll in ScreenCatalog.pageScrolls(in: window) {
                guard let document = scroll.documentView else { continue }
                let clip = scroll.contentView
                let top = document.isFlipped ? 0 : max(0, document.frame.height - clip.bounds.height)
                clip.scroll(to: NSPoint(x: clip.bounds.origin.x, y: top))
                scroll.reflectScrolledClipView(clip)
            }
            for _ in 0..<15 {
                host.layoutSubtreeIfNeeded()
                await Task.yield()
                try? await Task.sleep(for: .milliseconds(20))
            }
            // The canvas may not end inside a row: after the last layout no outermost page scroll
            // view may still report a document taller than its clip, so a short canvas fails the
            // run loudly instead of cutting the last row silently.
            for scroll in ScreenCatalog.pageScrolls(in: window) {
                guard ScreenCatalog.isOutermostPageScroll(scroll), let document = scroll.documentView else { continue }
                let reported = document.frame.height + scroll.contentInsets.top + scroll.contentInsets.bottom
                if reported > scroll.contentView.bounds.height + 0.5 {
                    Issue.record("a full-page canvas of \(Int(height)) points still cuts a page scroll view reporting \(Int(reported)) points")
                }
            }
        }
        if let afterLayout {
            afterLayout(window)
            for _ in 0..<15 {
                host.layoutSubtreeIfNeeded()
                await Task.yield()
                try? await Task.sleep(for: .milliseconds(20))
            }
        }
        if let endScroll {
            // After the hook and its layout passes, so a page anchor the hook set has already
            // scrolled to its section and cannot pull the picture back from the requested end.
            endScroll(window)
            for _ in 0..<5 {
                host.layoutSubtreeIfNeeded()
                await Task.yield()
                try? await Task.sleep(for: .milliseconds(20))
            }
        }
        var previous = capture(host, density: density)
        var repeats = 0
        for _ in 0..<20 {
            try? await Task.sleep(for: .milliseconds(200))
            let next = capture(host, density: density)
            if let next, let previous, pixels(next) == pixels(previous) {
                repeats += 1
                if repeats >= 4 { return next }
            } else {
                repeats = 0
            }
            previous = next
        }
        return previous
    }

    private static func capture(_ host: NSView, density: Int) -> NSBitmapImageRep? {
        guard var combined = bitmap(of: host, density: density) else { return nil }
        // A panel open over the page draws in its own window, so the capture lays each open
        // panel over the page bitmap, the menu panel and the custom panel alike.
        for panel in [TranscriberMenuPanelHost.shared.window, TranscriberCustomPanelHost.shared.window] {
            combined = composite(panel, over: combined, host: host, density: density)
        }
        return combined
    }

    /// Lays one open panel window over the page bitmap at its screen position. A panel that is
    /// closed or holds no drawn content yet leaves the bitmap unchanged.
    private static func composite(_ panelWindow: TranscriberMenuPanelWindow?, over base: NSBitmapImageRep,
                                  host: NSView, density: Int) -> NSBitmapImageRep {
        guard let window = host.window,
              let panelWindow,
              let panelContent = panelWindow.contentView,
              let panelBitmap = bitmap(of: panelContent, density: density),
              panelWindow.frame.width > 0, panelWindow.frame.height > 0 else { return base }
        let hostSize = host.bounds.size
        guard hostSize.width > 0, hostSize.height > 0 else { return base }
        let hostRect = host.convert(host.bounds, to: nil)
        let panelOrigin = window.convertPoint(fromScreen: panelWindow.frame.origin)
        let panelSize = panelWindow.frame.size
        let dx = panelOrigin.x - hostRect.minX
        let dyTop = hostRect.maxY - (panelOrigin.y + panelSize.height)
        guard let combined = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: base.pixelsWide, pixelsHigh: base.pixelsHigh,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ) else { return base }
        let scaleX = CGFloat(base.pixelsWide) / hostSize.width
        let scaleY = CGFloat(base.pixelsHigh) / hostSize.height
        combined.size = NSSize(width: base.pixelsWide, height: base.pixelsHigh)
        base.size = hostSize
        panelBitmap.size = panelSize
        let back = NSImage(size: hostSize)
        back.addRepresentation(base)
        let front = NSImage(size: panelSize)
        front.addRepresentation(panelBitmap)
        NSGraphicsContext.saveGraphicsState()
        if let context = NSGraphicsContext(bitmapImageRep: combined) {
            NSGraphicsContext.current = context
            back.draw(in: NSRect(x: 0, y: 0, width: base.pixelsWide, height: base.pixelsHigh))
            let destination = NSRect(x: dx * scaleX,
                                     y: (hostSize.height - dyTop - panelSize.height) * scaleY,
                                     width: panelSize.width * scaleX, height: panelSize.height * scaleY)
            front.draw(in: destination, from: .zero, operation: .sourceOver, fraction: 1)
        }
        NSGraphicsContext.restoreGraphicsState()
        return combined
    }

    private static func bitmap(of view: NSView, density: Int) -> NSBitmapImageRep? {
        view.layoutSubtreeIfNeeded()
        guard view.bitmapImageRepForCachingDisplay(in: view.bounds) != nil else { return nil }
        // One scale factor and one colour space for every picture: exactly density pixels for
        // each point, never the backing scale or the colour profile of the screen the host
        // window happens to sit on. Two runs on different Macs then give the same bytes, and a
        // surface that floats outside the zoom comes out byte-identical at 100 and 150 percent.
        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(ceil(view.bounds.width)) * density,
            pixelsHigh: Int(ceil(view.bounds.height)) * density, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        )?.retagging(with: .sRGB) else { return nil }
        bitmap.size = view.bounds.size
        view.cacheDisplay(in: view.bounds, to: bitmap)
        return bitmap
    }

    /// The raw pixel bytes, so two captures compare without PNG encoding.
    private static func pixels(_ bitmap: NSBitmapImageRep) -> Data? {
        guard let data = bitmap.bitmapData else { return nil }
        return Data(bytes: data, count: bitmap.bytesPerRow * bitmap.pixelsHigh)
    }

    /// Whether two pictures have one size and the same bytes.
    static func isEqual(_ first: NSBitmapImageRep, _ second: NSBitmapImageRep?) -> Bool {
        guard let second, first.pixelsWide == second.pixelsWide, first.pixelsHigh == second.pixelsHigh else { return false }
        return pixels(first) == pixels(second)
    }

    /// Whether the last `points` of the picture hold nothing but the ground of its corner.
    static func hasClearRightEdge(_ bitmap: NSBitmapImageRep, points: CGFloat, density: Int) -> Bool {
        guard let data = bitmap.bitmapData, !bitmap.isPlanar, bitmap.bitsPerSample == 8 else { return true }
        let samples = bitmap.bitsPerPixel / 8
        let width = min(Int(points) * density, bitmap.pixelsWide)
        let corner = (bitmap.pixelsWide - 1) * samples
        for y in 0..<bitmap.pixelsHigh {
            let row = y * bitmap.bytesPerRow
            for x in (bitmap.pixelsWide - width)..<bitmap.pixelsWide {
                for sample in 0..<samples where abs(Int(data[row + x * samples + sample]) - Int(data[corner + sample])) > 2 {
                    return false
                }
            }
        }
        return true
    }

    /// The picture without its colors, to see whether a state can still be named.
    static func grey(_ bitmap: NSBitmapImageRep) -> NSBitmapImageRep {
        bitmap.converting(to: .genericGamma22Gray, renderingIntent: .default) ?? bitmap
    }
}

extension ScreenshotReferenceRenderTests.Shot {
    /// The same picture with a step that runs once the view has laid out in its window.
    func opening(_ hook: @escaping (Fixture, NSWindow) -> Void) -> Self {
        var shot = self
        shot.afterLayout = hook
        return shot
    }

    /// The same picture whose canvas grows with the zoom, so a state that needs the room draws
    /// at every zoom and the pair compares as one capture at two scales.
    func growingCanvas() -> Self {
        var shot = self
        shot.growsCanvasWithZoom = true
        return shot
    }

    /// The same picture under other conditions, named after them, such as `buttons--hover-grey`.
    /// `keepsName` leaves the name, for a run that changes every picture in one way.
    func drawn(_ requested: [String], keepsName: Bool = false) throws -> Self {
        var shot = self
        for term in requested {
            guard term == "window" else {
                try shot.terms.add(term)
                continue
            }
            if let windowView {
                shot = shot.inWindow(windowView)
            } else if resolvedCanvas != .window {
                throw ShotTerms.Unknown(description: "\(name) is no page of the window")
            }
        }
        if !keepsName, !requested.isEmpty {
            shot.name += "--" + requested.joined(separator: "-")
            shot.state += ", drawn as " + requested.joined(separator: ", ")
        }
        return shot
    }

    private func inWindow(_ windowView: @escaping (Fixture) -> AnyView) -> Self {
        Self(name: name, state: state, size: ScreenCatalog.window, zoom: zoom, prepare: prepare, view: windowView,
             afterLayout: afterLayout, canvas: .window, terms: terms,
             growsCanvasWithZoom: growsCanvasWithZoom, measuresSidebarWidth: measuresSidebarWidth)
    }

    /// The same picture with a form over the dimmed main window, for a run that names the
    /// window size. The form draws at that size, where the sheet's layout caps itself to the
    /// window that presents it. A run that names no size keeps the sheet alone on its own canvas.
    func overSizedWindow(_ view: @escaping (Fixture, NSSize) -> AnyView) -> Self {
        var shot = self
        shot.sizedWindowView = view
        return shot
    }

    /// The window form a run draws at the size it names. The name stays, so no picture changes
    /// its name, and the canvas becomes the window's, which the run's size then sets.
    fileprivate func inSizedWindow(_ form: @escaping (Fixture, NSSize) -> AnyView, at size: NSSize) -> Self {
        Self(name: name, state: state, size: size, zoom: zoom, prepare: prepare, view: { fixture in form(fixture, size) },
             afterLayout: afterLayout, canvas: .window, terms: terms,
             growsCanvasWithZoom: growsCanvasWithZoom, measuresSidebarWidth: measuresSidebarWidth)
    }

    /// A surface that floats outside the window. A run at another zoom fails when it changes.
    func atActualSize() -> Self {
        var shot = self
        shot.canvas = .actualSize
        return shot
    }

    /// A surface that floats outside the window on the page ground, for a gallery whose own view
    /// paints no ground: an actual-size canvas paints none of its own, so the catalog lays the
    /// page ground under the view here. A run at another zoom fails when it changes.
    func atActualSizeOnPageGround() -> Self {
        var shot = atActualSize()
        let view = shot.view
        shot.view = { fixture in
            AnyView(view(fixture)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(TranscriberTheme.backgroundBase))
        }
        return shot
    }
}

// MARK: - 4. SCREENS
@MainActor
enum ScreenCatalog {
    static let window = NSSize(width: 1225, height: 800)
    static let narrow = NSSize(width: 860, height: 760)

    /// The main page of every tab, for one run over the whole window at one zoom and size.
    static let mainPages = [
        "01-meetings-list", "02-meetings-today", "04-meeting-notes", "05-meeting-transcript", "07-meeting-recording-side-by-side",
        "12-people", "14-meetings-activity", "15-dictations", "17-dictionary", "21-insights", "22-shortcuts", "23-about",
        "26-settings-general", "27-settings-dictation", "28-settings-meetings", "29-settings-appearance", "30-settings-experimental",
        "31-models-dictation", "57-templates-structured", "59-widgets-page",
    ]

    private static func page(_ name: String, _ state: String, size: NSSize = window, zoom: TranscriberZoomStep? = nil,
                             scalesHeightWithZoom: Bool = false, levels: [CGFloat]? = nil,
                             prepare: @escaping (Fixture) -> Void) -> ScreenshotReferenceRenderTests.Shot {
        var shot = ScreenshotReferenceRenderTests.Shot(name: name, state: state, size: size, zoom: zoom, prepare: prepare, view: { fixture in
            levels.map { AnyView(fixture.dashboard.environment(\.meetingRecordingRenderLevels, $0)) }
                ?? AnyView(fixture.dashboard)
        })
        // A full page measured at 100 percent grows its canvas height by the zoom, so the
        // whole page stays in the picture at 150 percent too.
        shot.scalesHeightWithZoom = scalesHeightWithZoom
        // The dashboard draws the window's sidebar, so a zoom pair can be checked on its width.
        shot.measuresSidebarWidth = true
        return shot
    }

    /// A page with a live recording bar, whose wave draws the invented level pattern. A headless
    /// render hears silence, so without the pattern the bar draws flat bars or the quiet words.
    /// A shot whose notice says the microphone is silent passes quiet levels, so its wave agrees
    /// with its words.
    private static func recordingPage(_ name: String, _ state: String, size: NSSize = window, zoom: TranscriberZoomStep? = nil,
                                      levels: [CGFloat] = TranscriberRecordingBarLogic.sampleSpeech,
                                      pane: RecordingLayoutMode? = nil,
                                      prepare: @escaping (Fixture) -> Void) -> ScreenshotReferenceRenderTests.Shot {
        var shot = ScreenshotReferenceRenderTests.Shot(name: name, state: state, size: size, zoom: zoom, prepare: prepare,
              view: { AnyView($0.dashboard.environment(\.meetingRecordingRenderLevels, levels)
                                          .environment(\.meetingRecordingRenderPane, pane)) })
        shot.measuresSidebarWidth = true
        return shot
    }

    /// Thirty invented lines of a live transcript, in the form the live pane parses, so a
    /// recording picture's transcript pane overflows its window and an end scroll has a last
    /// line to rest on. Every word is invented.
    private static let longLiveTranscript = """
    [00:02] You: Let us start with the launch checklist.
    [00:38] Others: The store page copy is final.
    [01:21] You: And the screenshots?
    [01:39] Others: Still in review, two of them need a retake.
    [02:31] You: I will retake them this afternoon.
    [03:13] Others: The pricing page needs the same pass.
    [03:57] You: Noted, I will fold it into the same review.
    [04:44] Others: The beta list is ready to send.
    [05:25] You: Send it after the review, not before.
    [06:15] Others: Agreed, Friday morning then.
    [07:00] You: The invite list is still missing two names.
    [07:44] Others: I will add them before lunch.
    [08:29] You: Thanks. The demo script is the open item now.
    [09:12] Others: I will walk through it tomorrow.
    [09:59] You: Keep it under ten minutes.
    [10:43] Others: It runs eight today.
    [11:27] You: Good. The support macros need one more answer.
    [12:14] Others: Which one is missing?
    [12:57] You: The refund question, the answer is still draft.
    [13:40] Others: I will finish it before the review.
    [14:28] You: Then we are ready for Friday.
    [15:08] Others: One last thing, the press kit.
    [15:48] You: It waits until the launch date is fixed.
    [16:33] Others: Understood, I will hold it.
    [17:14] You: Let us close the checklist here.
    [17:53] Others: The last item is the release note.
    [18:35] You: Draft it after the review.
    [19:21] Others: I will have it ready by Thursday.
    [20:05] You: Perfect, that closes the list.
    [20:47] Others: Thanks everyone, talk on Friday.
    """

    /// A Models page state in the main window with its sidebar, as the operator sees it. `preview`
    /// opens the details as their own view where the pane does not stand beside the list.
    private static func modelsPage(_ name: String, _ state: String, size: NSSize = window, zoom: TranscriberZoomStep? = nil,
                                   preview: ModelsRenderPreview = ModelsRenderPreview(),
                                   prepare: @escaping (Fixture) -> Void) -> ScreenshotReferenceRenderTests.Shot {
        var shot = ScreenshotReferenceRenderTests.Shot(name: name, state: state, size: size, zoom: zoom, prepare: prepare,
              view: { AnyView($0.dashboard.environment(\.modelsRenderPreview, preview)) }, canvas: .window)
        shot.measuresSidebarWidth = true
        return shot
    }

    /// The veil keeps its size at every zoom, so only a narrow surface makes the card stack.
    private static let narrowVeil = NSSize(width: 420, height: 790)

    /// The Meeting now veil, drawn in the full-display panel class the app presents.
    private static func veil(_ name: String, _ state: String, size: NSSize = NSSize(width: 1120, height: 790),
                             zoom: TranscriberZoomStep? = nil,
                             prepare: @escaping (Fixture) -> Void) -> ScreenshotReferenceRenderTests.Shot {
        .init(name: name, state: state, size: size, zoom: zoom, prepare: prepare,
              view: { $0.meetingVeil }, inVeilPanel: true)
    }

    /// The Settings page's content at its former 940 by 640 point size, or a size grown by a zoom step.
    static let settingsWindow = NSSize(width: 940, height: 640)

    private static func settings(_ name: String, _ state: String, size: NSSize = settingsWindow, zoom: TranscriberZoomStep? = nil, prepare: @escaping (Fixture) -> Void) -> ScreenshotReferenceRenderTests.Shot {
        .init(name: name, state: state, size: size, zoom: zoom, prepare: prepare, view: { $0.settingsWindow },
              canvas: .window, windowView: { $0.dashboard })
    }

    /// The Calendars part of the real Settings page, scrolled to its heading. The jump picture
    /// stays at the top of the page, where its panel opens on the section an earlier jump picked.
    private static func calendarShot(_ name: String, _ state: String, _ example: Fixture.CalendarExample) -> ScreenshotReferenceRenderTests.Shot {
        let height: CGFloat
        switch example {
        case .accounts, .newEvent: height = 860
        case .consent, .setup, .editEvent, .denied, .empty, .loading: height = 940
        case .jump: height = 680
        }
        let shot = settings(name, state, size: NSSize(width: settingsWindow.width, height: height)) { fixture in
            fixture.showCalendars(example)
            // The anchor is set before the page appears as well as after its first layout, so the
            // scroll to the Calendars section happens at every zoom and each named state shows
            // its own rows instead of the plain top of the page. The jump example sets none: its
            // open panel hangs from the page header, and a scroll would carry it out of the window.
            guard example != .jump else { return }
            fixture.appState.settingsSearchAnchor = SettingsMeetingsCopy.jumpAnchor(forSection: "Calendars")
        }
        // The window keeps its size under the zoom, so the page overflows at 150 percent and an
        // end-scrolled picture rests on the last real rows instead of repeating the plain shot.
        // The consent box, the expanded Client ID block, the failed-save notice, the denied
        // notice, the empty account card and the loading shimmer stand below the section head,
        // under the fold at a larger zoom, so those pictures scroll the named state into the
        // window itself. The anchor is left as the prepare set it, because setting it again
        // here would scroll back to the head after the reveal.
        return shot.opening { fixture, window in
            guard example != .jump else { return }
            switch example {
            case .consent:
                reveal("Allow editing for", in: window)
            case .setup:
                reveal("Application (client) ID", in: window)
            case .editEvent:
                reveal("Google couldn't save this edit", in: window)
            case .denied:
                reveal("Calendar access is off", in: window)
            case .empty:
                reveal("No accounts connected", in: window)
            case .loading:
                reveal("Checking calendar access", in: window)
            default:
                fixture.appState.settingsSearchAnchor = SettingsMeetingsCopy.jumpAnchor(forSection: "Calendars")
            }
        }
    }

    /// A widgets editor picture on the real Appearance page in the main window: the shared store
    /// seeded with the board, the editor state pinned through the render input, and the page
    /// scrolled to the Widgets section once the pane has laid out. Wide pictures draw at the
    /// editor's design page, 1440 by 900, and at the standard window, 1225 by 800, where the
    /// editor stacks its panel under the board instead of beside it.
    private static func widgetsPage(
        _ name: String,
        _ state: String,
        size: NSSize = NSSize(width: 1440, height: 900),
        screen: WidgetScreen = .widgets,
        select: Int? = nil,
        kinds: [WidgetSpot.Kind] = WidgetSpot.Kind.gallery,
        looks: [String?] = [],
        calendarAllowed: Bool = true,
        moving: Bool = false,
        loading: Bool = false,
        hover: Int? = nil,
        visit: Int? = nil,
        conflict: String? = nil,
        refusedStep: (columns: Int, rows: Int)? = nil,
        scrollsToEnd: Bool = false
    ) -> ScreenshotReferenceRenderTests.Shot {
        let shot = ScreenshotReferenceRenderTests.Shot(
            name: name, state: state, size: size,
            prepare: { fixture in
                fixture.seedWidgets(kinds, looks: looks, screen: screen)
                fixture.widgetsEditorRender = WidgetsEditorRenderState(
                    startsMoving: moving, loading: loading, initialHover: hover, initialConflict: conflict,
                    initialVisit: visit, initialRefusedStep: refusedStep, selected: select,
                    screen: screen, now: SampleLibrary.base, usesSamples: true,
                    calendarAllowed: calendarAllowed)
                fixture.appState.selectedSettingsPane = .appearance
                fixture.show(.settings)
            },
            view: { $0.dashboard })
        return shot.opening { fixture, window in
            if scrollsToEnd {
                scrollToEnd(window)
            } else {
                // The Widgets section stands below the fold of the Appearance page, so the
                // picture scrolls the real page to it once the pane has laid out.
                fixture.appState.settingsSearchAnchor = SettingsSearchIndex.anchor("Widgets")
            }
        }
    }

    /// A Meetings list row's registry id, not the open meeting page's.
    /// Insights alone, for the states the dashboard passes through too fast to photograph.
    private static func insightsState(_ name: String, _ state: String, pinned: Date? = nil, hovered: Int? = nil,
                                      zoom: TranscriberZoomStep? = nil, size: NSSize = NSSize(width: 1240, height: 900),
                                      load: @escaping (InsightsRange) async throws -> InsightsSnapshot) -> ScreenshotReferenceRenderTests.Shot {
        var shot = sheet(name, state, width: 0, size: size) { _ in
            AnyView(InsightsView(initialSection: .words, loadSnapshot: load, loadCuriosity: { _, _ in nil }, onBack: {},
                                 restingPinnedDay: pinned, restingHoverIndex: hovered, clock: { InsightsBoardFixture.now }))
        }
        shot.zoom = zoom
        shot.canvas = .window
        return shot
    }

    /// The scroll views of the page in a window: every scroll view except one lying wholly inside
    /// the sidebar width at the leading edge, which is the sidebar's own list and keeps its top.
    fileprivate static func pageScrolls(in window: NSWindow) -> [NSScrollView] {
        func scrolls(_ view: NSView) -> [NSScrollView] {
            // A meeting page is a scroll view of its own around the lists inside it.
            ((view as? NSScrollView).map { [$0] } ?? []) + view.subviews.flatMap(scrolls)
        }
        guard let content = window.contentView else { return [] }
        // The widest the sidebar column ever draws, its closing hairline included.
        let sidebarWidth = rem(DashboardWindowLayout.sidebarWidth) + 1
        return scrolls(content).filter { scroll in
            let frame = scroll.convert(scroll.bounds, to: content)
            return frame.minX < 0 || frame.maxX > sidebarWidth
        }
    }

    /// Whether no other scroll view holds this one. Only an outermost scroll view's document is
    /// the page's own height. A list inside it scrolls within the page's document, so it neither
    /// sets a full-page canvas nor lends its room to the page.
    fileprivate static func isOutermostPageScroll(_ scroll: NSScrollView) -> Bool {
        var ancestor = scroll.superview
        while let view = ancestor {
            if view is NSScrollView { return false }
            ancestor = view.superview
        }
        return true
    }

    /// Scrolls the page so the rendered element whose label or text starts with `prefix` stands in the
    /// window, below the fixed head with the card heading that holds it and one section gap above
    /// it, never past the end and never below 0. The settings form realizes every row, so the
    /// element exists even below the fold. A picture whose named state stands under the section
    /// head uses this after the page has laid out.
    fileprivate static func reveal(_ prefix: String, in window: NSWindow) {
        NSApp.accessibilitySetValue(true, forAttribute: NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface"))
        guard let content = window.contentView,
              let node = RenderedAccessibilityNode.all(content).first(where: { $0.text.contains { $0.hasPrefix(prefix) } }) else {
            Issue.record("the page shows no element that reads \(prefix)")
            return
        }
        // The element reports its place on the screen, the scroll views work in the window.
        let onScreen = node.frame
        guard !onScreen.isNull, !onScreen.isEmpty else { return }
        let frame = window.convertFromScreen(onScreen)
        // Aim above the element by the card heading that holds it plus one section gap, so the
        // picture proves the spacing above the card instead of cutting the card at its top
        // flush under the fixed head.
        let aim = rem(SettingsFormMetrics.cardHeadingTopSpacing + SettingsFormMetrics.cardHeadingBottomSpacing
                      + TranscriberPageGrid.cardGap)
        for scroll in pageScrolls(in: window) {
            guard let document = scroll.documentView else { continue }
            let clip = scroll.contentView
            let rect = document.convert(frame, from: nil)
            guard document.frame.intersects(rect) else { continue }
            let room = max(0, document.frame.height - clip.bounds.height)
            let y = document.isFlipped
                ? min(max(rect.minY - aim, 0), room)
                : min(max(rect.maxY - clip.bounds.height + aim, 0), room)
            clip.scroll(to: NSPoint(x: clip.bounds.origin.x, y: y))
            scroll.reflectScrolledClipView(clip)
        }
    }

    /// Scrolls the page to its last row, for a picture of its foot. A scroll view keeps its
    /// horizontal origin: the app leaves a columns strip or a tab strip where it stands while a
    /// column scrolls down, and only the vertical axis moves to the end. A lazy stack reports
    /// only the rows it has realized, so the first document height is an estimate and one layout
    /// pass can still leave the clip past the last real row. Each scroll therefore scrolls to
    /// max(0, document + room under it - clip), lays out, reads the height again and clamps once more, and
    /// repeats until the offset and the height stand still, so the clip never starts below the
    /// last realized row and never rests past the end or below 0.
    fileprivate static func scrollToEnd(_ window: NSWindow) {
        guard let content = window.contentView else { return }
        for _ in 0..<20 {
            var moved = false
            for scroll in pageScrolls(in: window) {
                guard let document = scroll.documentView else { continue }
                let clip = scroll.contentView
                var lastOffset: CGFloat?
                var lastHeight: CGFloat?
                for _ in 0..<20 {
                    let cap = max(0, document.frame.height + scroll.contentInsets.bottom - clip.bounds.height)
                    let target = document.isFlipped ? cap : 0
                    if clip.bounds.origin.y != target {
                        clip.scroll(to: NSPoint(x: clip.bounds.origin.x, y: target))
                        scroll.reflectScrolledClipView(clip)
                        moved = true
                    }
                    content.layoutSubtreeIfNeeded()
                    // Read the height again after the layout pass and clamp once more, so a
                    // stack that realized shorter than it estimated cannot leave the clip past
                    // its last row.
                    let realized = max(0, document.frame.height + scroll.contentInsets.bottom - clip.bounds.height)
                    let y = min(max(clip.bounds.origin.y, 0), realized)
                    if y != clip.bounds.origin.y {
                        clip.scroll(to: NSPoint(x: clip.bounds.origin.x, y: y))
                        scroll.reflectScrolledClipView(clip)
                        content.layoutSubtreeIfNeeded()
                        moved = true
                    }
                    let offset = clip.bounds.origin.y
                    let height = document.frame.height
                    if lastOffset == offset && lastHeight == height { break }
                    lastOffset = offset
                    lastHeight = height
                }
            }
            if !moved { break }
        }
    }

    /// A page shot whose content can exceed its window keeps an always-visible bar, and the knob
    /// is drawn from the page's real scroll view where content is cut: an off-screen capture
    /// reserves the room the bar takes but paints no knob. The app's own setting stays automatic.
    fileprivate static func withPageScrollBar(_ shot: ScreenshotReferenceRenderTests.Shot) -> ScreenshotReferenceRenderTests.Shot {
        var shot = shot
        shot.terms.showsScrollBars = true
        let hook = shot.afterLayout
        shot.afterLayout = { fixture, window in
            hook?(fixture, window)
            PageScrollKnob.lay(over: window)
        }
        return shot
    }

    /// The knob of the page's own scroll view, drawn in the room the always-visible bar reserves.
    /// It reads the scroll view as it is captured and draws nothing where the whole page is in
    /// sight, so a page that fits keeps no knob.
    private final class PageScrollKnob: NSView {
        private weak var scroll: NSScrollView?

        static func lay(over window: NSWindow) {
            for scroll in pageScrolls(in: window) {
                let knob = PageScrollKnob(frame: scroll.bounds)
                knob.scroll = scroll
                scroll.addSubview(knob, positioned: .above, relativeTo: nil)
            }
        }

        override var isFlipped: Bool { true }

        override func draw(_ dirtyRect: NSRect) {
            guard let scroll, let document = scroll.documentView else { return }
            let seen = scroll.contentView.bounds
            let length = document.frame.height
            guard length > seen.height + 1 else { return }
            let room = NSScroller.scrollerWidth(for: .regular, scrollerStyle: .legacy)
            let height = bounds.height * seen.height / length
            let offset = document.isFlipped ? seen.origin.y : length - seen.maxY
            let travelled = min(1, max(0, offset / (length - seen.height)))
            let knob = NSRect(x: bounds.width - room, y: (bounds.height - height) * travelled,
                              width: room, height: height).insetBy(dx: room / 4, dy: 2)
            NSColor(white: 1, alpha: 0.3).setFill()
            NSBezierPath(roundedRect: knob, xRadius: knob.width / 2, yRadius: knob.width / 2).fill()
        }
    }

    private static func isMeetingRow(_ itemID: String) -> Bool {
        itemID.hasPrefix("meeting-") && !itemID.hasPrefix("meeting-page-")
    }

    private static func sheet(_ name: String, _ state: String, width: CGFloat, size: NSSize? = nil, prepare: @escaping (Fixture) -> Void = { _ in }, _ view: @escaping (Fixture) -> AnyView) -> ScreenshotReferenceRenderTests.Shot {
        .init(name: name, state: state, size: size, fitWidth: width, prepare: prepare, view: { fixture in
            // A fixed size taller than the sheet fills below it with the page, never the host's white.
            guard size != nil else { return AnyView(view(fixture).background(TranscriberTheme.backgroundBase)) }
            return AnyView(view(fixture)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .background(TranscriberTheme.backgroundBase))
        }, canvas: .sheet)
    }

    /// The full height of a long page at the main window width, so the whole page is one picture.
    /// The chat composer stays pinned to the bottom edge, as in the window.
    static let fullHeights: [String: CGFloat] = [
        // The General form ends with the Data card's Meeting history row; the height carries that
        // row whole with the card and page insets below it, so no row is cut at the canvas edge.
        "settings-general": 1180, "settings-dictation": 1390, "settings-meetings": 3166,
        "settings-appearance": 2434, "settings-experimental": 920,
        "insights": 2000,
        "shortcuts": 3140, "about": 830,
    ]

    private static func full(_ key: String) -> NSSize? {
        // A settings full picture hugs the form's own column, 784 points wide and grown by the
        // zoom like the height; the window pages keep the window width.
        fullHeights[key].map { NSSize(width: settingsKeys.contains(key) ? TranscriberPageGrid.formColumn : window.width, height: $0) }
    }

    /// The long pages that still draw as Settings content alone, drawn whole at that width. The
    /// Shortcuts and About pages draw in the main window now, so their full pictures take the
    /// window width like the other window pages.
    static let settingsKeys: Set<String> = [
        "settings-general", "settings-dictation", "settings-meetings", "settings-appearance", "settings-experimental",
    ]

    static func shots(empty: Fixture) -> [ScreenshotReferenceRenderTests.Shot] {
        var shots: [ScreenshotReferenceRenderTests.Shot] = [
            page("01-meetings-list", "Meetings opening on its default Columns view at All meetings: column 1 with All meetings, Unfiled and the folders, the Today band above the columns, day-grouped meeting rows with a folder chip, an avatar stack, the time and the length, the one-row header with the full path, the meta figure and the view switch, and the preview pane") { $0.showToday() },
            page("01b-meetings-action-panel", "Meetings list with the action panel open for the selected meeting") { fixture in
                fixture.showToday()
                fixture.openPanel = .actions
            },
            page("01c-meetings-chat-panel", "Meetings list with the floating Ask panel open over the lower corner of the page") { fixture in
                fixture.showToday()
                fixture.openPanel = .chat
            },
            page("01c-meetings-chat-panel-200", "Meetings at 200 percent zoom: the compact rail resolves to one title-first list level while the preview hides, with the floating Ask panel open over the lower corner of the page", zoom: .percent200) { fixture in
                fixture.showToday()
                fixture.openPanel = .chat
            },
            page("01b-meetings-action-panel-min", "Meetings at the 520 point minimum window with the Actions panel open: it is titled with the meeting the list highlights and starts with that meeting's own actions",
                 size: NSSize(width: 520, height: 760)) { fixture in
                fixture.showToday()
                fixture.openPanel = .actions
            },
            page("01c-meetings-chat-panel-min", "Meetings list with the floating Ask panel at the foot of the 520 point minimum window, under a header that keeps All meetings, Open meeting and Actions",
                 size: NSSize(width: 520, height: 760)) { fixture in
                fixture.showToday()
                fixture.openPanel = .chat
            },
            page("01c-meetings-chat-panel-expanded", "Meetings list with the floating Ask panel opened on a saved conversation: the 44 point header with its title and model, the gray question pill, the plain answer and the composer, inside one frame") { fixture in
                fixture.showToday()
                fixture.openChatConversation()
                fixture.chatPanelExpanded = true
                fixture.openPanel = .chat
            },
            page("01f-meetings-search-counts", "Meetings searched for \"launch\": the shared search bar with its total, and each meeting's match count in title, notes and transcript") { fixture in
                fixture.showToday()
                fixture.listSearch = "launch"
            },
            page("01d-meetings-narrow", "Meetings in a narrow window: one list level at All meetings with the rows of the wide page, no row of page actions, Move and Ask in the bar and no preview pane", size: narrow) { $0.showToday() },
            page("01d-meetings-narrow-root", "The library root in a narrow window, one click on Meetings in the path away: All meetings and Unfiled with their counts, then the Folders header with its add button and the top-level folders, and no meeting rows", size: narrow) { fixture in
                fixture.showToday()
                fixture.controller.openFolderBrowser(.library)
            },
            page("01z-meetings-compact-rail-root", "The library root at 740 by 900 with the 68 point rail: All meetings selected above Unfiled and the top-level folders, and the library summary in the 243 point preview",
                 size: NSSize(width: 740, height: 900)) { fixture in
                fixture.showFolderBrowser(.list)
                fixture.sidebarPresentation.update(isCompact: true)
            },
            page("01s-sidebar-compact-rail-600", "Meetings list at a 600 point compact width: the sidebar is the 68 point icon rail and the compact rail keeps one title-first list level while the preview hides before titles squeeze",
                 size: NSSize(width: 600, height: 760)) { fixture in
                fixture.showToday()
                fixture.sidebarPresentation.update(isCompact: true)
            },
            page("01t-sidebar-compact-overlay-600", "Meetings list at a 600 point compact width with the sidebar opened as the overlay: the full 196 point sidebar on a raised surface with a shadow, the esc key cap and a close mark in its header, a scrim over the detail and the detail width unchanged",
                 size: NSSize(width: 600, height: 760)) { fixture in
                fixture.showToday()
                fixture.sidebarPresentation.update(isCompact: true)
                fixture.sidebarPresentation.openOverlay()
            },
            page("01ta-sidebar-compact-overlay-folder", "The Workshops folder at 740 by 900 with the sidebar opened as the overlay: the esc key cap and a close mark in its header, the keyboard's ring on the open Workshops row and the page dimmed beside it",
                 size: NSSize(width: 740, height: 900)) { fixture in
                fixture.showFolderBrowser(.list, folder: "Workshops")
                fixture.sidebarRenderState = SidebarRenderState(focusedFolderID: fixture.folderID("Workshops"))
                fixture.sidebarPresentation.update(isCompact: true)
                fixture.sidebarPresentation.openOverlay()
            },
            page("01z-meetings-compact-rail-740", "Meetings at 740 by 900 matching the Rail board: the 68 point rail, the Meetings then All meetings path header with the view switch, the search row with the sort and scope chips, Privacy and the date menu, one list level beside the 243 point preview and the action bar heading the page with the total, Move, Open meeting, Ask and Actions",
                 size: NSSize(width: 740, height: 900)) { $0.showToday() },
            page("01h-meetings-grouped-by-folder", "Meetings root in Icons view: All meetings and Unfiled pinned above the Folders section of timeline tiles, the icon-size slider in the one-row header beside the view switch, and the library summary in the preview pane") { fixture in
                fixture.showFolderBrowser(.icons)
                fixture.seedTodayEvents()
            },
            page("01l-meetings-grouped-collapsed", "Meetings root in List view: the sortable header over Name, Latest, Last meeting, Meetings, Recorded and People, All meetings and Unfiled first, Client projects folded open to show Workshops, and the folder summary in the preview pane") { fixture in
                fixture.showFolderBrowser(.list)
                if let client = fixture.folderID(SampleLibrary.clientFolderName), let workshops = fixture.folderID("Workshops") {
                    fixture.browserRender?.selection = .folder(workshops)
                    fixture.browserRender?.expanded = [client]
                }
            },
            page("01m-meetings-folder-filter-grouped", "Icons view inside Client projects: the Workshops tile in the Folders section, then the folder's own meetings as week-grouped list rows rather than thumbnails, and the path Meetings, Client projects in the header") { fixture in
                fixture.showFolderBrowser(.icons, folder: "Client projects")
            },
            page("01i-meetings-unfiled", "Unfiled in List view with a search for \"Quillet\": the one matching meeting row and the Unfiled summary in the preview pane") { fixture in
                fixture.showFolderBrowser(.list, folder: "Unfiled", query: "Quillet")
            },
            page("01k-meetings-compact-icons-preview", "Icons view at a 900 point window: All meetings is highlighted, the header names it as what Return opens and the preview pane summarises the whole library", size: NSSize(width: 900, height: 760)) { fixture in
                fixture.showFolderBrowser(.icons)
            },
            page("01j-meetings-grouped-narrow", "Icons view at the root in a narrow window: no row of page actions and no preview pane, the timeline tiles in as many columns as fit, the whole path row above them, and the header naming All meetings as what Return opens", size: narrow) { fixture in
                fixture.showFolderBrowser(.icons)
            },
            page("01j-meetings-grouped-narrow-150", "Icons view at the root at 150 percent zoom in the operator's window: as many folder tiles in a row as fit, and the Today band with its count, key hint and fold button in sight", zoom: .percent150) { fixture in
                fixture.showFolderBrowser(.icons)
                fixture.showLiveDay()
            },
            page("01n-folder-browser-inside", "Icons view inside Client projects with Brennix Labs onboarding selected: its list row on the selection plate, the meeting notes and person chips in the preview pane, and the header path ending in the meeting") { fixture in
                fixture.showFolderBrowser(.icons, folder: "Client projects")
                if let id = fixture.browserMeetingID("Brennix Labs onboarding") {
                    fixture.browserRender?.selection = .meeting(id)
                }
            },
            page("01o-folder-browser-columns", "Columns view inside Client projects with Brennix Labs onboarding selected: column 1, the Client projects column with Workshops and its week-grouped meetings, and the meeting notes in the preview pane") { fixture in
                fixture.showFolderBrowser(.columns, folder: "Client projects")
                if let id = fixture.browserMeetingID("Brennix Labs onboarding") {
                    fixture.browserRender?.selection = .meeting(id)
                }
            },
            page("01p-folder-browser-action-panel", "Meetings browser with the action panel open: the View rows Icons, List and Columns with Date range, New folder and the first Sort by row, whole rows down to the More below line") { fixture in
                fixture.showFolderBrowser(.icons)
                fixture.openPanel = .actions
            },
            page("01q-folder-browser-path-menu", "The caret beside the Meetings part of the header path bar opened as the app's own Menu panel anchored under it: the library root, All meetings, Unfiled and the top-level folders") { fixture in
                fixture.showFolderBrowser(.icons)
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0 == "folder-path-root" })
            },
            page("01q-folder-browser-path-hidden", "Folder browser on a 740 point window two folders deep: the middle of the path folds into an ellipsis, opened as the app's own Menu panel with the hidden parts, each one a way to its place",
                 size: NSSize(width: 740, height: 800)) { fixture in
                fixture.showFolderBrowser(.list, folder: "Workshops")
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0 == "folder-path-hidden" })
            },
            page("01r-folder-browser-sort-menu", "Folder browser with the toolbar sort chip opened as the app's own Menu panel anchored under it: the five sort keys under Sort by with the current key checked and the two directions under Order") { fixture in
                fixture.showFolderBrowser(.icons)
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0 == "folder-sort-chip" })
            },
            page("01u-browser-all", "Merged browser at 1440 by 900 after the All meetings artboard: the Today band across the full width, column 1, day groups with folder chips and avatar stacks, and the preview pane", size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.showFolderBrowser()
                fixture.controller.openFolderBrowser(.all)
                fixture.seedTodayEvents()
                // The row rests at its first card with every card in view, so no fade or arrow draws.
                fixture.stripRender = TodayStripRenderState(leadingCard: 0, visibleCards: 24)
            },
            page("01y-browser-columns-root", "Columns view at the Meetings root: column 1 alone with All meetings selected, the Folders header with its add button, and the library summary in the preview pane") { fixture in
                fixture.showFolderBrowser(.columns)
            },
            page("01y1-browser-columns-root-150", "Columns view at the Meetings root at 150 percent zoom: All meetings, Unfiled and every folder are two-line place rows of one height, each naming its newest meeting", size: NSSize(width: 1840, height: 1200), zoom: .percent150) { fixture in
                fixture.showFolderBrowser(.columns)
            },
            page("01y2-browser-columns-renaming", "Columns view at the Meetings root with Client projects being renamed: the name field sits inside the folder's place row, above its newest meeting, and the row keeps the height of the others") { fixture in
                fixture.showFolderBrowser(.columns)
                fixture.browserRender?.renaming = fixture.folderID("Client projects")
            },
            page("01v-browser-nested", "Merged browser at 1440 by 900 inside Client projects, Workshops: three columns, the parent column in compact rows, the Workshops meetings grouped This week, Last week and by month, and person chips in the preview pane", size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.showFolderBrowser(folder: "Workshops")
            },
            page("01w-browser-rail", "Compact rail inside Client projects, Workshops at 740 by 900: the 68 point sidebar rail, the workshops path header and view switch, one title-first list level and the 243 point preview pane", size: NSSize(width: 740, height: 900)) { fixture in
                fixture.showFolderBrowser(folder: "Workshops")
            },
            page("01x-browser-person", "Person state open from a row inside Workshops on the one avatar trigger: at 100 percent the face opens the person card with the initials avatar, name, meetings together, last meeting, shared folders, and Open in People, Meetings with the person and Rename speaker in the Menu panel; at 150 percent the rows show only the +N count, which opens the person chooser on the same trigger", size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.showFolderBrowser(folder: "Workshops")
            }.opening { fixture, window in
                let id = fixture.browserMeetingID("Example review") ?? -1
                // At 150 percent the row stands below the fold, where no trigger region registers
                // and the menu would not open, so the shot would draw the plain browser instead of
                // the person state its name promises. Scroll the row into view first, as a person
                // would. The 100 percent form keeps the scroll it has today.
                if TranscriberTheme.zoom.factor > 1 { reveal("Example review", in: window) }
                fixture.openItemContextMenu(in: window, where: { $0 == "avatar-\(id)-0" })
            },
            sheet("01e-meetings-pane-long-notes", "Meetings list detail pane: the Copy summary button beside the title, long notes drawn as markdown and scrolling under the pinned facts, a long people list folded to two names and a count",
                  width: 330, size: NSSize(width: 330, height: 760)) { fixture in
                AnyView(MeetingsDetailPane(meeting: fixture.longNotesMeeting, event: nil, folders: [],
                                           controller: fixture.controller, presetPeople: SampleLibrary.manyPeople,
                                           onCopySummary: { _ in true }))
            },
            sheet("01g-meetings-pane-markdown", "Meetings list detail pane: notes with every markdown block, headings of all six levels, rules, nested lists, checkboxes, a table and code",
                  width: 330) { fixture in
                AnyView(MeetingsDetailPane(meeting: fixture.fullMarkdownMeeting, event: nil, folders: [],
                                           controller: fixture.controller, presetPeople: SampleLibrary.people,
                                           onCopySummary: { _ in true }))
            },
            page("02-meetings-today", "All meetings with the Today band across the full width: a processing, a live and three upcoming meetings as cards, the finished group and the day line above the list and the preview pane") { fixture in
                fixture.showToday()
                fixture.seedTodayEvents()
                fixture.startLiveCapture()
                // The row rests at its first card with every card in view, so no fade or arrow draws.
                fixture.stripRender = TodayStripRenderState(leadingCard: 0, visibleCards: 24)
            },
            page("02d-meetings-today-capture-mode", "The Today band with the capture mode set per event: the switch on each upcoming card and on the live card") { fixture in
                fixture.showToday()
                fixture.seedTodayEvents()
                fixture.startLiveCapture()
                fixture.liveCaptureMode(.call)
                // The mode stands on the next event, whose card stays in view at 620 points of
                // page, so the sign shows at 150 percent as well as at 100.
                fixture.appState.eventCaptureModes = ["fixture-today-0": .inPerson]
            },
            veil("56-meeting-now-before-start", "Meeting now veil before the start, covering the whole display: the clock with Starts in 42 sec and the time range, the title, Google Meet, the attendee stack and names, the Capture label above the named Live meeting and In person switch with its source explanation, then Join & transcribe with its chevron at the left and Snooze 1 min and Dismiss with Escape at the right") { fixture in
                fixture.showMeetingNowOverlay(started: false)
            },
            veil("56b-meeting-now-started", "Meeting now veil after the start: the same clock row reads Started 2 min ago in place, with the same capture block and actions") { fixture in
                fixture.showMeetingNowOverlay(started: true)
            },
            veil("56c-meeting-now-no-link", "Meeting now veil for an event without a link: the No meeting link badge beside the countdown, no platform row, Capture with In person on its line and Microphone only., and Transcribe only with no chevron") { fixture in
                fixture.showMeetingNowOverlay(started: false, noLink: true)
            },
            veil("56d-meeting-now-narrow", "Meeting now veil on a 420 point wide surface, where the actions no longer fit one row of the card: Join & transcribe spans its row with the chevron, and Snooze 1 min and Dismiss group below", size: narrowVeil) { fixture in
                fixture.showMeetingNowOverlay(started: false)
            },
            veil("56j-meeting-now-no-link-zoomed", "Meeting now veil for an event without a link on a 420 point wide surface: the No meeting link badge takes its own line under the countdown and the time range, and Transcribe only spans its row above Snooze 1 min and Dismiss", size: narrowVeil) { fixture in
                fixture.showMeetingNowOverlay(started: false, noLink: true)
            },
            veil("56e-meeting-now-terminal-artwork", "Meeting now veil Options state over the decorative Terminal scanlines: the split chevron's action panel open below it with Join only marked for Return and Transcribe only") { fixture in
                fixture.showMeetingNowOverlay(started: false, themeID: "terminal")
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0 == "meeting-now.alternatives" })
            },
            veil("56f-meeting-now-aurora-artwork", "Meeting now veil Live state over the Aurora artwork: the opaque card keeps every line off the changing light, with In person selected and Microphone only. as its consequence") { fixture in
                fixture.showMeetingNowOverlay(started: false, themeID: "aurora")
                fixture.veilCaptureMode = .inPerson
            },
            veil("56g-meeting-now-now-playing-artwork", "Meeting now veil Soon state over the Lo-fi Rain artwork: the remaining time shown once in the clock row, with no media controls") { fixture in
                fixture.showMeetingNowOverlay(started: false, themeID: "lofi")
            },
            veil("56h-meeting-now-observatory-final-minute", "Meeting now veil Final state over the Nebula artwork: the clock mark and Starts in 3 sec in amber on the solid card, with the same capture block and actions") { fixture in
                fixture.showMeetingNowOverlay(started: false, secondsAhead: 3, themeID: "nebula")
            },
            veil("56i-meeting-now-blocked", "Meeting now veil with microphone access off: the warning notice Microphone access is off. with Review access above the actions, and Join only as the one primary action with no chevron") { fixture in
                fixture.showMeetingNowOverlay(started: false)
                fixture.veilBlocked = true
            },
            calendarShot("28a-calendar-accounts", "Settings page, Meetings section, scrolled to Calendars: two connected accounts with their Show boxes, Can edit events on one and View only on the other, the Mac calendars card and an upcoming event with Edit event", .accounts),
            calendarShot("28b-calendar-consent", "Settings page, Calendars section, asking before the Microsoft account is allowed to edit events: the account and the scope are named, with Cancel and Continue to Microsoft", .consent),
            calendarShot("28c-calendar-setup", "Settings page, Calendars section, with Microsoft Graph setup open and no client ID: the field, Save, the line that says which ID to enter and Open app registrations", .setup),
            calendarShot("28d-calendar-new-event", "Settings page, Calendars section, with the new event form in place of the calendar cards", .newEvent),
            calendarShot("28e-calendar-edit-event", "Settings page, Calendars section, editing an event after a failed save: the error and the draft stay in the form", .editEvent),
            calendarShot("28f-calendar-empty", "Settings page, Calendars section, with no accounts connected: the account card explains how to add one, Add event is off and the Mac calendars card stays", .empty),
            calendarShot("28g-calendar-loading", "Settings page, Calendars section, while the accounts are checked: a shimmer block in the account card above the Mac calendars card", .loading),
            calendarShot("28h-calendar-jump", "Settings page, Meetings section, back at the top with Jump to section open again after an earlier jump to Calendars, which stays marked", .jump),
            calendarShot("28i-calendar-denied", "Settings page, Calendars section, with Mac calendar access off: Review access in the Mac card while the account controls stay available", .denied),
            widgetsPage("57-widgets-editor", "Widgets section of the Appearance pane: the screen picker, Saved on this Mac and Undo above a quiet board well with eight widget tiles and one dashed Add widget tile, the Add a widget list beside it and the hint below"),
            widgetsPage("57-widgets-editor-1225x800", "Widgets section of the Appearance pane at 1225 by 800: the screen picker, Saved on this Mac and Undo above a quiet board well with eight widget tiles and one dashed Add widget tile, the Add a widget list beside it and the hint below", size: NSSize(width: 1225, height: 800)),
            widgetsPage("57b-widgets-editor-inspector", "Widgets section with the clock widget selected: the ring and grip on its tile, and the inspector in place of the gallery with Display, Card, Text alignment, 24-hour time, the size steppers, Move widget, the grid position, Remove and Done", select: 0),
            widgetsPage("57b-widgets-editor-inspector-1225x800", "Widgets section at 1225 by 800 with the clock widget selected: the ring and grip on its tile, and the inspector in place of the gallery with Display, Card, Text alignment, 24-hour time, the size steppers, Move widget, the grid position, Remove and Done", size: NSSize(width: 1225, height: 800), select: 0),
            widgetsPage("57c-widgets-editor-home", "Widgets section on the Up next screen: the middle columns kept for the agenda with the next meeting, a date and a dictation tile beside it and dashed Add widget tiles in the free places", screen: .home, kinds: [.clock, .dictation]),
            widgetsPage("57c-widgets-editor-home-1225x800", "Widgets section at 1225 by 800 on the Up next screen: the middle columns kept for the agenda with the next meeting, a date and a dictation tile beside it and dashed Add widget tiles in the free places", size: NSSize(width: 1225, height: 800), screen: .home, kinds: [.clock, .dictation]),
            widgetsPage("57d-widgets-bluetooth", "Widgets section with the Bluetooth audio widget alone on the board: sample paired devices with the current output first and dashed Add widget tiles in the free places", kinds: [.bluetooth]),
            widgetsPage("57d-widgets-bluetooth-1225x800", "Widgets section at 1225 by 800 with the Bluetooth audio widget alone on the board: sample paired devices with the current output first and dashed Add widget tiles in the free places", size: NSSize(width: 1225, height: 800), kinds: [.bluetooth]),
            widgetsPage("57e-widgets-editor-move", "Widgets section moving the clock widget: dotted guides in the well, Place clock here in the free tile, and Finish moving with the arrow, Return and Escape help in the inspector", select: 0, kinds: Array(WidgetSpot.Kind.gallery.dropLast()), moving: true),
            widgetsPage("57e-widgets-editor-move-1225x800", "Widgets section at 1225 by 800 moving the clock widget: dotted guides in the well, Place clock here in the free tile, and Finish moving with the arrow, Return and Escape help in the inspector", size: NSSize(width: 1225, height: 800), select: 0, kinds: Array(WidgetSpot.Kind.gallery.dropLast()), moving: true),
            widgetsPage("57f-widgets-editor-permission", "Widgets section with calendar access off: the Calendar and Up next tiles and gallery rows say Calendar access is off and offer Review", calendarAllowed: false),
            widgetsPage("57f-widgets-editor-permission-1225x800", "Widgets section at 1225 by 800 with calendar access off: the Calendar and Up next tiles and gallery rows say Calendar access is off and offer Review", size: NSSize(width: 1225, height: 800), calendarAllowed: false),
            widgetsPage("57g-widgets-editor-empty", "Widgets section with no widgets: Add your first widget with its Add clock button in the well and the gallery beside it", kinds: []),
            widgetsPage("57g-widgets-editor-empty-1225x800", "Widgets section at 1225 by 800 with no widgets: Add your first widget with its Add clock button in the well and the gallery beside it", size: NSSize(width: 1225, height: 800), kinds: []),
            widgetsPage("57h-widgets-editor-narrow", "Widgets section in a narrow window: the board above a two column gallery", size: NSSize(width: 720, height: 940)),
            widgetsPage("57i-widgets-hover", "Widgets section with the clock under the pointer: the grip on its tile and the clock row lit in the gallery, one slot free so the gallery is not full", kinds: Array(WidgetSpot.Kind.gallery.dropLast()), hover: 0),
            widgetsPage("57i-widgets-hover-1225x800", "Widgets section at 1225 by 800 with the clock under the pointer: the grip on its tile and the clock row lit in the gallery, one slot free so the gallery is not full", size: NSSize(width: 1225, height: 800), kinds: Array(WidgetSpot.Kind.gallery.dropLast()), hover: 0),
            widgetsPage("57o-widgets-keyboard", "Widgets section with the keyboard on the board: the dashed ring on the clock the arrow keys reached, before Return opens its options", visit: 0),
            widgetsPage("57o-widgets-keyboard-1225x800", "Widgets section at 1225 by 800 with the keyboard on the board: the dashed ring on the clock the arrow keys reached, before Return opens its options", size: NSSize(width: 1225, height: 800), visit: 0),
            widgetsPage("57j-widgets-loading", "Widgets section while the board loads: eight shimmer tiles and one dashed Add widget tile beside the gallery", kinds: Array(WidgetSpot.Kind.gallery.dropLast()), loading: true),
            widgetsPage("57j-widgets-loading-1225x800", "Widgets section at 1225 by 800 while the board loads: eight shimmer tiles and one dashed Add widget tile beside the gallery", size: NSSize(width: 1225, height: 800), kinds: Array(WidgetSpot.Kind.gallery.dropLast()), loading: true),
            widgetsPage("57k-widgets-conflict", "Widgets section on the Up next screen moving the date tile onto the agenda columns: the warning line under the board names the date tile and the tile keeps its last place, with Finish moving and the arrow, Return and Escape help in the inspector",
                        screen: .home, select: 0, kinds: [.clock, .dictation], moving: true,
                        refusedStep: (columns: 2, rows: 0)),
            widgetsPage("57k-widgets-conflict-1225x800", "Widgets section at 1225 by 800 on the Up next screen moving the date tile onto the agenda columns: the warning line under the board names the date tile and the tile keeps its last place, with Finish moving and the arrow, Return and Escape help in the inspector",
                        size: NSSize(width: 1225, height: 800), screen: .home, select: 0, kinds: [.clock, .dictation], moving: true,
                        refusedStep: (columns: 2, rows: 0)),
            widgetsPage("57l-widgets-narrow-scrolled", "Widgets section in a narrow window scrolled to the two column gallery below the board", size: NSSize(width: 720, height: 780), scrollsToEnd: true),
            widgetsPage("57m-widgets-narrow-selected", "Widgets section in a narrow window with the clock selected: the two column inspector below the board", size: NSSize(width: 720, height: 800), select: 0),
            widgetsPage("57n-widgets-looks", "The other widget looks on one board: date, world clocks, meeting preparation, countdown, system readings and the compact music tile", kinds: [.clock, .clock, .calendar, .upNext, .systemStats, .music], looks: ["date", "world", "prep", "countdown", nil, "compact"]),
            widgetsPage("57n-widgets-looks-1225x800", "The other widget looks on one board at 1225 by 800: date, world clocks, meeting preparation, countdown, system readings and the compact music tile", size: NSSize(width: 1225, height: 800), kinds: [.clock, .clock, .calendar, .upNext, .systemStats, .music], looks: ["date", "world", "prep", "countdown", nil, "compact"]),
            page("02j-meetings-today-live-actions", "The Today band with the live card selected and the action panel filtered by \"stop\": Stop recording in Recording and Stop and discard in the Delete group") { fixture in
                fixture.showToday()
                fixture.seedTodayEvents()
                fixture.startLiveCapture()
                fixture.liveCaptureMode(.call)
                if let live = fixture.appState.meetingRows.first(where: { $0.status == .recording }) {
                    fixture.renderSelection = .today(.meeting(live.id))
                }
                fixture.openPanel = .actions
                fixture.openPanelQuery = "stop"
            },
            page("02b-meetings-today-quiet-day", "All meetings on a day with nothing recorded yet: the Today header says so and names the next event") { $0.showQuietDay() },
            page("02c-meetings-today-folder", "A folder holding a meeting from today: the Today band with that meeting alone and no calendar events, above its meetings grouped This week and by month") { fixture in
                fixture.showToday()
                fixture.seedTodayEvents()
                fixture.showFolder()
            },
            page("02e-meetings-today-finished", "The Today band with two finished meetings folded behind Finished (2) under the cards") { fixture in
                fixture.showToday()
                fixture.seedTodayEvents()
                fixture.seedTodayMeeting("Marrow intake review", start: SampleLibrary.base.addingTimeInterval(-5_400),
                                         minutes: 20, status: .noteOnly)
                fixture.startLiveCapture()
            },
            page("02f-meetings-today-finished-expanded", "The Today band with the finished group open and one of its meetings selected, with its notes in the preview pane") { fixture in
                fixture.showToday()
                fixture.seedTodayEvents()
                fixture.seedTodayMeeting("Marrow intake review", start: SampleLibrary.base.addingTimeInterval(-5_400),
                                         minutes: 20, status: .noteOnly)
                fixture.startLiveCapture()
                fixture.finishedExpanded = true
                if let id = fixture.appState.meetingRows.first(where: { $0.title == SampleLibrary.meetingTitles[0] })?.id {
                    fixture.renderSelection = .today(.meeting(id))
                }
            },
            page("02g-meetings-today-finished-only", "The Today band on a day with two finished meetings: no cards, the finished group, and the next morning's meeting in the header") { fixture in
                fixture.showFinishedDay([
                    (title: "Marrow intake review", minutesAgo: 120, minutes: 25, status: .completed),
                    (title: "Solstice pricing workshop", minutesAgo: 60, minutes: 20, status: .noteOnly),
                ])
            },
            page("02h-meetings-today-finished-many", "The Today band on a long day: the five latest of seven finished meetings, and a line that points at the list for the rest") { fixture in
                fixture.showFinishedDay([
                    (title: "Kestrel onboarding prep", minutesAgo: 360, minutes: 25, status: .completed),
                    (title: "Orbital budget review", minutesAgo: 300, minutes: 25, status: .completed),
                    (title: "Tessellate roadmap sync", minutesAgo: 240, minutes: 20, status: .noteOnly),
                    (title: "Halcyon launch retro", minutesAgo: 180, minutes: 25, status: .completed),
                    (title: "Vesper hiring loop", minutesAgo: 120, minutes: 20, status: .noteOnly),
                    (title: "Wrenfield design critique", minutesAgo: 60, minutes: 25, status: .completed),
                    (title: "Marrow partner review", minutesAgo: 15, minutes: 20, status: .noteOnly),
                ])
                fixture.finishedExpanded = true
            },
            page("02k-meetings-today-not-asked", "The Today band before Calendar access was asked: today's finished and processing meetings, and one row with Allow access and a close button") { $0.showCalendarAccess(.notDetermined) },
            page("02l-meetings-today-access-off", "The Today band with Calendar access off: today's meetings, and one row with Open System Settings and a close button") { $0.showCalendarAccess(.denied) },
            page("02m-meetings-today-add-only", "The Today band with add-only Calendar access: the row names it, with Open System Settings") { $0.showCalendarAccess(.writeOnly) },
            page("02n-meetings-today-nothing-left", "The Today band with Calendar access and no event left: the header says that no more meetings follow today") { $0.showCalendarAccess(.fullAccess) },
            page("02o-meetings-today-next-day", "The Today band with no event left today: the header names the first meeting of tomorrow") { $0.showCalendarAccess(.fullAccess, tomorrow: true) },
            page("02q-meetings-today-folded", "The Today band folded on a day with a recording: the Up next line with its range, capture mode, Join only and the button that shows the cards again") { $0.showLiveDay(folded: true) },
            page("02r-meetings-today-many", "The Today band on a day with sixteen events coming up: one row of cards that scrolls sideways, and the list below it") {
                $0.showLiveDay(events: 16)
                // The row rests one card in with cards hidden on both sides, so both fades and
                // both arrows draw.
                $0.stripRender = TodayStripRenderState(leadingCard: 1, visibleCards: 4)
            },
            page("02-meetings-today-150", "The Today band at 150 percent zoom in the operator's window: one header line with the finished group, one row of cards, the day line and the list below", zoom: .percent150) {
                $0.showLiveDay()
                // The row rests at its first card with every card in view, so no fade or arrow draws.
                $0.stripRender = TodayStripRenderState(leadingCard: 0, visibleCards: 24)
            },
            page("02e-meetings-today-finished-150", "The compact Today band with its finished group open, at 150 percent zoom", zoom: .percent150) { fixture in
                fixture.showLiveDay()
                fixture.finishedExpanded = true
            },
            page("02p-meetings-today-columns", "The Today band across the full width above Columns view, with the next event selected and its details in the preview pane") { fixture in
                fixture.showFolderBrowser(.columns)
                fixture.controller.openFolderBrowser(.all)
                fixture.showLiveDay()
                // The row rests at its first card with every card in view, so no fade or arrow draws.
                fixture.stripRender = TodayStripRenderState(leadingCard: 0, visibleCards: 24)
                fixture.renderSelection = .today(.event("fixture-today-0"))
            },
            page("02s-meetings-today-root", "The Today band at the Meetings root above the List view of places") { fixture in
                fixture.showFolderBrowser(.list)
                fixture.showLiveDay()
            },
            page("02i-meetings-today-finished-narrow", "The Today band on a narrow page: cards wrap to a second row and the finished group is open", size: narrow) { fixture in
                fixture.showToday()
                fixture.seedTodayEvents()
                fixture.seedTodayMeeting("Marrow quarterly planning and partner intake review across the product, design, research, sales and support teams",
                                         start: SampleLibrary.base.addingTimeInterval(-5_400), minutes: 20, status: .noteOnly)
                fixture.startLiveCapture()
                fixture.finishedExpanded = true
            },
            // The fixture day, so the empty Today band names the same date on every run.
            page("03-meetings-empty", "Meetings with an empty library: the folder column with All meetings, Unfiled and Folders beside one merged empty pane reading No meetings yet with Start meeting Command-N and Import audio, and the action bar heading the page with 0 meetings, Ask and Actions") { $0.showToday() },
            page("04-meeting-notes", "A finished meeting open on its notes: the meetings column, the slim header, the Notes and Transcript tabs over the document and the action bar") { $0.open(meeting: $0.openMeetingID) },
            page("04b-meeting-action-panel", "A finished meeting with the action panel open under the Actions button of its header bar: copy, show notes, show transcript and ask, then the first Recording rows, whole rows down to the More below line") { fixture in
                fixture.open(meeting: fixture.openMeetingID)
                fixture.openPanel = .actions
            },
            page("04c-meeting-chat-panel", "A finished meeting with the floating Ask panel open over the lower corner of the page, and Copy notes, Ask and Actions in the header bar at the top") { fixture in
                fixture.open(meeting: fixture.openMeetingID)
                fixture.openPanel = .chat
            },
            page("04d-meeting-narrow-no-column", "A finished meeting in a narrow window: one pane fills the width and the context rail hides", size: narrow) {
                $0.open(meeting: $0.openMeetingID)
            },
            page("04m-meeting-notes-1440", "Approved Notes board at 1440 by 900: path bar, 104 point header with the open person card, inset player card, Notes and Transcript tabs, reading notes with decisions and action items, context rail and action bar",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting()
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(
                    duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks
                )
                fixture.meetingPersonCardRender = MeetingPersonCardRender(personIndex: 1, meetingCount: 28)
            },
            page("04n-meeting-narrow-740", "Approved Narrow board at 740 by 900: 68 point icon rail, 44 point title inset, 584 point player card, one Notes pane, the tab actions beside the tabs, Copy notes, Ask and Actions once in the header bar and no context rail",
                 size: NSSize(width: 740, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting()
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(
                    duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks
                )
            },
            page("04p-notes-editor-1440", "Approved notes Editor board at 1440 by 900: always-editable notes with caret in Summary, no fixed toolbar, decisions with time links, action items with owner, due and timestamp chips, tab actions beside the tabs, the Notes page header with Saved on this Mac and the compact Add notes row",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting()
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks)
                let caret = (Fixture.boardNotes.components(separatedBy: "## Summary\n")[1].components(separatedBy: "\n")[0] as NSString).range(of: "before").location
                fixture.meetingNotesEditorRender = NotesEditorRenderState(caretBlockIndex: 1,
                                                                          caretRange: NSRange(location: max(0, caret - 1), length: 0),
                                                                          savedStatusLabel: "Saved on this Mac")
            },
            page("04q-notes-drag-1440", "Approved notes Drag board at 1440 by 900: grouped action items by owner, hover handles on the dragged row, floating 660 point tilted preview, 2 point drop line with its dot and the Assign to Jordan Vale label",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting(notes: Fixture.groupedBoardNotes)
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks)
                var render = NotesEditorRenderState(grouped: true, selectedBlockIndex: 2, hoveredBlockIndex: 2)
                render.dragBlockIndex = 2
                render.dragTargetBlockIndex = 3
                render.dragAssignName = "Jordan Vale"
                fixture.meetingNotesEditorRender = render
            },
            page("04r-notes-block-menu-1440", "Approved notes Block board at 1440 by 900: decision block on its selected plate, the 268 point block action TranscriberActionPanel with Search actions, the 224 point Turn into second panel with More types",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting(notes: Fixture.blockBoardNotes)
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks)
                var render = NotesEditorRenderState(selectedBlockIndex: 1)
                render.activeBlockMenuIndex = 1
                render.turnIntoOpen = true
                render.toolbarBlockType = .numberedList
                fixture.meetingNotesEditorRender = render
            },
            page("04s-notes-slash-1440", "Approved notes Slash board at 1440 by 900: slash trigger in an empty line under Summary, the 486 point two-column Search blocks TranscriberActionPanel with Meeting, Text, Lists and Other blocks groups",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting(notes: Fixture.slashBoardNotes)
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks)
                var render = NotesEditorRenderState()
                render.slashIndex = 1
                render.toolbarBlockType = .text
                fixture.meetingNotesEditorRender = render
            },
            page("04t-notes-select-1440", "Approved notes Select board at 1440 by 900: selected text on the dictionary import task with the neutral selection plate and the bar of two rows above it: block type, marks, lists, More and Ask, then the four writing skills",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting(notes: Fixture.decisionsAndTasksNotes)
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks)
                var render = NotesEditorRenderState(selectedBlockIndex: 6)
                render.selectionBubbleIndex = 6
                render.selectionBubbleRange = NSRange(location: 6, length: 17)
                render.toolbarBlockType = .todo
                // The selected row scrolls into view only where it stands below the fold.
                render.revealsBlockIndex = 6
                fixture.meetingNotesEditorRender = render
            },
            page("04u-notes-review-1440", "Approved notes Review board at 1440 by 900: the 696 point Ask suggestion card under the selected task with Improve writing, Ask · On this Mac, proposed text, quiet Discard and primary Accept",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting(notes: Fixture.decisionsAndTasksNotes)
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks)
                var render = NotesEditorRenderState()
                render.toolbarBlockType = .todo
                render.suggestionTitle = "Improve writing"
                render.suggestionProvider = "Ask · On this Mac"
                render.suggestionText = "Import the workshop dictionary on a clean Mac and verify accented names."
                render.suggestionBlockIndex = 6
                render.revealsBlockIndex = 6
                fixture.meetingNotesEditorRender = render
            },
            page("04v-notes-tasks-1440", "Approved notes Tasks board at 1440 by 900: action items grouped by owner with counts, checkboxes, owner, due and timestamp chips, add item rows and the block handle on the edited task",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting(notes: Fixture.groupedBoardNotes)
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks)
                fixture.meetingNotesEditorRender = NotesEditorRenderState(grouped: true, selectedBlockIndex: 2, hoveredBlockIndex: 2, toolbarBlockType: .todo)
            },
            page("04w-notes-narrow-740", "Approved notes Narrow board at 740 by 900: 68 point rail, 584 point content with no fixed toolbar, a selected phrase in Summary with the floating bar of two rows beside it, the shortened Regenerate tab action and right-aligned decision time links",
                 size: NSSize(width: 740, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting()
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks)
                var render = NotesEditorRenderState(selectedBlockIndex: 1)
                render.selectionBubbleIndex = 1
                render.selectionBubbleRange = NSRange(location: 4, length: 20)
                fixture.meetingNotesEditorRender = render
            },
            sheet("04x-notes-actions-840", "Approved notes Actions board at 840 by 540: the 792 point Transcript and All meetings cards with 48 point headers, each led by its 38 point header action bar, page actions, find and search rows and 42 point rows",
                  width: 840, size: NSSize(width: 840, height: 540)) { _ in
                AnyView(ActionsBoardPreview())
            },
            page("05m-meeting-transcript-1440", "Approved Transcript board at 1440 by 900: the find bar with the exporter query and 2 of 4 count, speaker gutter turns with the active 08:24 row and shared search highlight, context rail and action bar",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting()
                fixture.meetingPageRenderDocumentMode = .transcript
                fixture.meetingTranscriptRenderFind = MeetingTranscriptRenderFind(query: "exporter", matchIndex: 1)
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(
                    duration: 1_920, currentTime: 507, rate: 1, isPlaying: true, peaks: SampleLibrary.waveformPeaks
                )
            },
            recordingPage("07m-meeting-recording-1440", "Approved Recording board at 1440 by 900: path bar layout chooser, 104 point header, 44 point recording bar with 21:09, the model line under it, two panes My notes and Live transcript with Live and Following live, and Live meeting action bar",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                try? fixture.prepareBoardRecordingMeeting()
            },
            page("05p-meeting-transcript-speaker-picker", "The people picker open under the second turn's speaker: the search field, Every line of the voice with each person and the current one marked, New person and the Just this line page",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting(transcript: Fixture.boardVoicesTranscript)
                fixture.meetingPageRenderDocumentMode = .transcript
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(
                    duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks
                )
            }.opening { _, window in
                // The picker opens from its trigger registry, so no synthesized press leaves a
                // transcript row dimmed.
                if !TranscriberMenuTriggerRegistry.shared.open(matching: { $0 == "transcript-speaker-1" }, in: window) {
                    Issue.record("no speaker picker trigger to open")
                }
            }.growingCanvas(),
            recordingPage("07n-meeting-recording-no-notes-1440", "A live meeting with no notes yet: My notes holds one quiet row with Add notes, no editor frame and no toolbar, beside the live transcript",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                try? fixture.prepareBoardRecordingMeeting(notes: "")
            },
            page("10m-meeting-processing-1440", "Processing board at 1440 by 900: 960 point Processing on this Mac progress banner with Recording saved, indeterminate Transcribing and Summary Waiting for transcript rows, 760 point editable My notes and My notes action bar",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                try? fixture.prepareBoardProcessingMeeting()
            },
            page("04h-meeting-action-panel-view", "A meeting's action panel filtered by \"meeting\": the View rows that show, hide and search the meetings column and step through meetings") { fixture in
                fixture.open(meeting: fixture.openMeetingID)
                fixture.openPanel = .actions
                fixture.openPanelQuery = "meeting"
            },
            page("04g-meeting-narrow-search", "A meeting in a narrow window with its action panel filtered by \"search\": Search meetings opens the app's search where the column has no room", size: narrow) { fixture in
                fixture.open(meeting: fixture.openMeetingID)
                fixture.openPanel = .actions
                fixture.openPanelQuery = "search"
            },
            sheet("04i-meeting-notes-reading-markdown", "Notes with every markdown block in the reading type, as quick notes and imported manual notes draw them off the page edge",
                  width: 640) { _ in
                AnyView(MeetingNotesView(markdown: SampleLibrary.fullMarkdownNotes).background(TranscriberTheme.backgroundBase))
            },
            page("04j-meeting-markdown", "A finished meeting whose notes use every markdown block: headings of all six levels, rules, nested lists, checkboxes, a table and code",
                 size: NSSize(width: window.width, height: 1500)) { $0.openFullMarkdown() },
            page("05-meeting-transcript", "A finished meeting with no notes, open on its transcript") { $0.open(meeting: $0.transcriptMeetingID) },
            page("06-meeting-player", "A finished meeting with a saved recording and its player") { fixture in
                fixture.open(meeting: fixture.playerMeetingID)
                fixture.pinPlayerToStoredLength()
            },
            page("06c-meeting-part-without-text", "A resumed meeting whose second part was recorded and has no text: the line that says its audio was kept, with Transcribe this part") { fixture in
                fixture.openMeetingWithUntranscribedPart()
                fixture.pinPlayerToStoredLength()
            },
            page("06c1-meeting-part-without-text-150", "The line of a resumed part without text at 150 percent zoom", size: NSSize(width: 1840, height: 1200), zoom: .percent150) { fixture in
                fixture.openMeetingWithUntranscribedPart()
                fixture.pinPlayerToStoredLength()
            },
            sheet("06b-meeting-player-scrub", "The player waveform part way through, with the pointer scrubbing ahead and its time", width: 640) { _ in
                AnyView(
                    RecordingWaveformView(peaks: SampleLibrary.waveformPeaks, progress: 0.4, duration: 1_800, presetHover: 0.62, onSeek: { _ in })
                        .frame(height: rem(44))
                        .padding(.horizontal, rem(12))
                        .padding(.top, rem(22))
                        .padding(.bottom, rem(6))
                        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
                        .padding(rem(20))
                )
            },
            recordingPage("07-meeting-recording-side-by-side", "A meeting recording live, notes and live transcript side by side. In the one-pane form the Transcript side shows thirty lines and a wrapped partial line, so the pane scrolls and the end form rests on the last line", pane: .transcriptOnly) { fixture in
                fixture.startRecording()
                // Thirty lines and a partial that wraps, so the transcript pane overflows at both
                // zooms and the end scroll moves it. The one-pane form shows the Transcript side.
                fixture.appState.liveMeetingTranscript = longLiveTranscript
                fixture.appState.liveMeetingPartialOthers = "And the release note goes out on Friday morning, once the last screenshot has been retaken"
            },
            recordingPage("07p-meeting-recording-notes-handle", "A live meeting with the plus and the grip beside the hovered first line of My notes, next to the live transcript") { fixture in
                fixture.replaceRecordingManualNotes("Ship the beta list this afternoon.\n\n- [ ] Send the invitations\n")
                fixture.startRecording()
                fixture.meetingManualNotesEditorRender = NotesEditorRenderState(hoveredBlockIndex: 0)
            },
            recordingPage("08-meeting-recording-narrow", "A meeting recording live in a narrow window, one pane with the Notes and Live switch", size: narrow) { $0.startRecording() },
            recordingPage("07b-meeting-recording-capture-mode", "A meeting recording In person: the capture mode control beside Stop and the mode on the recording tag") { fixture in
                fixture.startRecording()
                fixture.liveCaptureMode(.inPerson)
            },
            recordingPage("07c-meeting-recording-capture-refused", "A switch to Live meeting the engine refused: the control reads back In person and the header names the refusal") { fixture in
                fixture.startRecording()
                fixture.liveCaptureMode(.inPerson, refused: .call)
            },
            page("07e-meeting-starting", "A meeting that waits for an answer to a macOS question: Starting, what it waits for and Cancel, with no timer, no waveform and no Recording") { $0.startWaiting() },
            recordingPage("07f-meeting-recording-system-audio-refused", "A meeting recording with the microphone while system audio could not start: the bar names the chosen mode and the note says what is missing and offers Try again and Open permissions") { fixture in
                fixture.startRecording()
                fixture.appState.meetingCaptureStatus = MeetingCaptureStatus(systemAudio: .unavailable, systemAudioAccess: .refused)
            },
            recordingPage("07l-meeting-recording-paused-system-audio-failed", "A paused meeting whose system audio device failed while macOS allows it: the note does not say that the microphone records and names no permission") { fixture in
                fixture.startRecording()
                fixture.appState.isMeetingRecordingPaused = true
                fixture.appState.meetingCaptureStatus = MeetingCaptureStatus(systemAudio: .unavailable, systemAudioAccess: .allowed)
            },
            recordingPage("07g-meeting-recording-system-audio-waiting", "A meeting recording with the microphone in a narrow window while the macOS question for system audio is open", size: narrow) { fixture in
                fixture.startRecording()
                fixture.appState.meetingCaptureStatus = MeetingCaptureStatus(systemAudio: .starting, isQuestionOpen: true)
            },
            page("07h-meeting-start-failed", "A meeting whose recording did not start but holds notes: the cause in one sentence, Try again and Record with the microphone only") { fixture in
                fixture.failStart(keepingMeeting: true)
            },
            page("07i-meetings-start-failed", "Meetings after a start that kept nothing: the cause in one sentence, Try again and Record with the microphone only") { $0.failStart(keepingMeeting: false) },
            recordingPage("07j-meeting-recording-system-audio-silent", "A meeting recording with the microphone while system audio runs without a sound: the bar names the chosen mode and the note says what is missing and offers Try again and Open permissions") { fixture in
                fixture.startRecording()
                fixture.appState.meetingCaptureStatus = MeetingCaptureStatus(systemAudio: .silent)
            },
            page("07k-meetings-starting-compact", "The compact Meetings list while a meeting starts: its row says Starting in gray under the notice that nothing is recorded yet", size: narrow) { fixture in
                fixture.showToday()
                fixture.appState.activeMeetingCaptureID = fixture.recordingMeetingID
                fixture.appState.isMeetingStarting = true
                fixture.appState.meetingStartStatus = MeetingStartCopy.startQuestion
            },
            page("04k-meeting-capture-mode-stored", "A finished meeting that switched once: the header line names Live meeting, then In person") { fixture in
                fixture.openStoredCaptureModeMeeting()
            },
            recordingPage("09-meeting-recording-paused", "A meeting recording, paused") { fixture in
                fixture.startRecording()
                fixture.appState.isMeetingRecordingPaused = true
            },
            page("10-meeting-processing", "A meeting that stopped recording and is being processed, with the Notes and Transcript tabs over an empty notes row with Add notes, and the sidebar's Start meeting button above the processing pill") { $0.openProcessing($0.processingMeetingID) },
            recordingPage("07d-meeting-recording-action-panel", "A live meeting's action panel filtered by \"stop\": Stop recording with Command-period in Recording, and Stop and discard with Option-Command-period in its own Delete group, apart from Stop") { fixture in
                fixture.startRecording()
                fixture.openPanel = .actions
                fixture.openPanelQuery = "stop"
            },
            page("10c-meeting-processing-discard", "A meeting still processing after a plain Stop: filtering actions by stop shows Discard and stop processing in the slot Stop and discard held") { fixture in
                fixture.openProcessing(fixture.processingMeetingID)
                fixture.appState.discardableStopMeetingIDs = [fixture.processingMeetingID]
                fixture.openPanelQuery = "stop"
                fixture.openPanel = .actions
            },
            recordingPage("07o-meeting-recording-mic-silent", "A meeting recording while the microphone is silent: the amber notice directly under the recording bar, with Pause and Stop whole above it",
                         levels: Array(repeating: 0, count: 100)) { fixture in
                fixture.startRecording()
                fixture.warnSilentMicrophone()
            },
            page("07n-meeting-mic-silent-elsewhere", "The Meetings page while the recording meeting's microphone is silent: the same words stand under the sidebar's recording row",
                 levels: Array(repeating: 0, count: 100)) { fixture in
                fixture.showToday()
                fixture.startLiveCapture()
                fixture.warnSilentMicrophone()
            },
            page("11-search-results", "Global search opened from Meetings over the preserved draft: the shared panel with grouped results, editable query and the action footer hints") { fixture in
                fixture.showToday()
                fixture.seedTodayEvents()
                fixture.panelSearch = "Quillet"
                fixture.appState.globalSearchPresented = true
            },
            page("46g-panel-global-search-overlay", "Global search floating over the dimmed Meetings list with \"beta\" typed, as it shows after its fade in") { fixture in
                fixture.seedBetaSearchNotes()
                fixture.showToday()
                fixture.panelSearch = "beta"
                fixture.appState.globalSearchPresented = true
            },
            page("12-people", "People as a Finder list: the scope and sort chips, the sortable header, the unnamed voice pinned in its amber group above the people, a Contacts name with its lock beside a calendar name with its email, and the action bar reading People with the totals beside it, Edit email and Rename on Return for the selected person") { fixture in
                fixture.show(.people)
                fixture.peopleSelection = (try? fixture.store.searchMeetingPeople(query: SampleLibrary.people[1]).first?.personID)
                    .flatMap { $0 }.map(PeopleListLogic.personItemID)
            },
            page("12c-people-editing", "People with a name being edited in place and the first person's meetings folded out under the row: the field well with the caret, the header naming the person and the field with one Cancel and Save on Command-S") { fixture in
                fixture.show(.people)
                let first = (try? fixture.store.searchMeetingPeople(query: SampleLibrary.people[0]).first?.personID).flatMap { $0 }
                let second = (try? fixture.store.searchMeetingPeople(query: SampleLibrary.people[1]).first?.personID).flatMap { $0 }
                fixture.peopleExpanded = first
                fixture.peopleSelection = second.map(PeopleListLogic.personItemID)
                // The edit opens on the stored name, so closing the shot renames nobody.
                fixture.peopleEdit = second.map { PeopleInitialEdit(personID: $0, original: SampleLibrary.people[1], text: SampleLibrary.people[1]) }
            },
            page("12d-people-200", "People at 200 percent zoom: Source, Email and Last met give way in that order, and Name, Meetings and Voice stay", zoom: .percent200) { $0.show(.people) },
            page("12e-people-min", "People at the 520 point minimum window: Source, Email and Last met give way, and Name, Meetings and Voice stay",
                 size: NSSize(width: 520, height: 760)) { $0.show(.people) },
            page("12i-people-min-person", "People at the 520 point minimum window with a person selected: the header keeps the whole totals, Rename and Actions, and Edit email waits in the Actions panel",
                 size: NSSize(width: 520, height: 760)) { fixture in
                fixture.show(.people)
                fixture.peopleSelection = (try? fixture.store.searchMeetingPeople(query: SampleLibrary.people[1]).first?.personID)
                    .flatMap { $0 }.map(PeopleListLogic.personItemID)
            },
            page("12j-people-min-editing", "People at the 520 point minimum window with a name being edited: the header keeps the page, the person and Unsaved whole on its first line, and Cancel, the filled Save, Ask and Actions on a second",
                 size: NSSize(width: 520, height: 760)) { fixture in
                fixture.show(.people)
                let person = (try? fixture.store.searchMeetingPeople(query: SampleLibrary.people[1]).first?.personID).flatMap { $0 }
                fixture.peopleSelection = person.map(PeopleListLogic.personItemID)
                // The typed name is the stored one, so closing the shot renames nobody.
                fixture.peopleEdit = person.map { PeopleInitialEdit(personID: $0, original: "Jordan", text: SampleLibrary.people[1]) }
            },
            page("12f-people-voices", "People on the approved Voices board size: the compact rail, the Needs a name amber group with the Play a sample hint, two-line unnamed rows with speaker label and calendar meeting title, named rows and the action bar heading the page with the unnamed split",
                 size: NSSize(width: 740, height: 900)) { fixture in
                fixture.show(.people)
            },
            page("12b-people-action-panel", "People with the action panel open for the selected person: Rename and Edit email with their subtitles, play, show meetings, Merge with its disabled reason and Open a meeting, whole rows down to the More below line") { fixture in
                fixture.show(.people)
                fixture.peopleSelection = (try? fixture.store.searchMeetingPeople(query: SampleLibrary.people[0]).first?.personID)
                    .flatMap { $0 }.map(PeopleListLogic.personItemID)
                fixture.openPanel = .actions
            },
            page("13-people-empty", "People page with nobody yet: the People header, the shared borderless empty state with Start meeting Command-N and Import audio, and the action bar heading the page with the local voice sample note, Ask and Actions") { $0.show(.people) },
            page("14-meetings-activity", "Meetings on All activity: the scope chip, the figures with Privacy and the date menu in one gray line, one-line rows of every kind by day and the action bar") { fixture in
                fixture.show(.meetings)
                fixture.appState.meetingsActivity = .all
            },
            page("14b-meetings-activity-action-panel", "Meetings on All activity with the action panel open: the selected activity's actions, then Ask about activity, Show activity, Date range, Open insights and iCloud sync") { fixture in
                fixture.show(.meetings)
                fixture.appState.meetingsActivity = .all
                fixture.openPanel = .actions
            },
            page("14c-meetings-privacy-on", "Meetings with Privacy on: the switch lit in the search row and the note under it") { fixture in
                // The fixture day, so the Today band agrees with the live standup in the list.
                fixture.showToday()
                fixture.appState.privateMode = true
            },
            page("15-dictations", "Dictations: eight one-line dictations under the search field, Return to copy") { $0.show(.dictations) },
            page("15d-dictations-search-counts", "Dictations searched for \"the\": the shared search bar with its total, and each dictation's match count") { fixture in
                fixture.show(.dictations)
                fixture.listSearch = "the"
            },
            page("15e-dictations-matches", "Dictations on the approved Matches board size: the search with its clear button, the period-led stats strip, highlighted occurrences, the match count in its trailing column and the total, and the action bar at the top",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.show(.dictations)
                fixture.listSearch = "the"
            },
            page("15e2-dictations-matches-panel", "Dictations on the approved Matches board size with the action panel open over the match counts: the dictation's time and source as its header and the paste action naming the app in front",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.show(.dictations)
                fixture.listSearch = "the"
                fixture.openPanel = .actions
            },
            page("15b-dictations-action-panel", "Dictations with the action panel open: copy, paste into the app in front, details and delete, then the first Dictations rows, whole rows down to the More below line") { fixture in
                fixture.show(.dictations)
                fixture.openPanel = .actions
            },
            page("15c-dictations-sync-notice", "Dictations once the formatting setup tip is dismissed for the session: the setup slot stays quiet and Set up stays reachable under Setup in Actions") { fixture in
                // Later shots on this fixture show no Dictations page, so the skip may stay.
                _ = fixture.controller.updateConfig { $0.dictationFormattingSetupDismissed = true }
                fixture.appState.dictationsSetupTipsDismissed = true
                fixture.show(.dictations)
            },
            page("16-dictations-empty", "Dictations at 740 by 900 with none yet: the 68 point rail, the Dictations header, the Dictate into any text field state with the hold and release gesture row reading the configured prompt key cap, Change shortcut, and the action bar heading the page with No dictations yet, Ask and Actions", size: NSSize(width: 740, height: 900)) { fixture in
                // The empty page proves the first-time state, so the snapshot says the microphone
                // is allowed; a denied snapshot would draw the recovery state instead.
                fixture.appState.interactionPermissionSnapshot = InteractionPermissionSnapshot(microphone: true, accessibility: true, inputMonitoring: true, screenRecording: false)
                fixture.show(.dictations)
            },
            page("17-dictionary", "Dictionary as an editable table: the search bar with its filter and sort chips, the suggestions switch, the sortable column header and one row per word with every field shown with no idle input row, and the action bar reading Dictionary with the word count, Add word and Edit word") { fixture in
                DictionaryBrowserState.shared.openState = .none
                fixture.show(.dictionary)
            },
            page("17b-dictionary-editing", "Dictionary with one cell being edited in place: the Write as cell of a word in its field well, the header naming the word and the column with Editing, one Cancel and a disabled Save on Command-S") { fixture in
                // The edit opens on the stored text, so closing the shot saves nothing into the
                // fixture the later Dictionary shots draw.
                DictionaryBrowserState.shared.openState = .editing(
                    DictionaryCell(row: SampleLibrary.fixedID(3), column: .replacement), text: nil)
                fixture.show(.dictionary)
            },
            page("17c-dictionary-action-panel", "Dictionary with the action panel open for the selected word: edit, tags, match, duplicate, select and delete, whole rows down to the More below line") { fixture in
                DictionaryBrowserState.shared.openState = .none
                fixture.show(.dictionary)
                fixture.openPanel = .actions
            },
            page("17d-dictionary-bulk", "Dictionary with three words marked and the bulk bar: threshold, tag and delete for all of them") { fixture in
                DictionaryBrowserState.shared.openState = .marked([SampleLibrary.fixedID(2), SampleLibrary.fixedID(3), SampleLibrary.fixedID(5)])
                fixture.show(.dictionary)
            },
            page("17e-dictionary-search", "Dictionary searched for \"en\": the shared search bar with its clear button, and the match tinted in each word and replacement cell") { fixture in
                DictionaryBrowserState.shared.openState = .none
                fixture.show(.dictionary)
                fixture.listSearch = "en"
            },
            page("17f-dictionary-200", "Dictionary at 200 percent zoom: Added gives way first, the sort chip keeps its order in words, and the editable cells stay", zoom: .percent200) { fixture in
                DictionaryBrowserState.shared.openState = .none
                fixture.show(.dictionary)
            },
            page("17g-dictionary-min", "Dictionary at the 520 point minimum window: Added and Tags give way and Heard as, Write as and Match stay, and the header keeps Add word and Actions",
                 size: NSSize(width: 520, height: 760)) { fixture in
                DictionaryBrowserState.shared.openState = .none
                fixture.show(.dictionary)
            },
            page("17h-dictionary-tags", "Dictionary searched for en: the selected Dictionary target whole, the 3 tags count button on the fenkaru row and its keyboard-accessible Tags for Fen-Karu panel listing the full tag names with check marks and Add tag") { fixture in
                DictionaryBrowserState.shared.query = DictionaryQuery()
                DictionaryBrowserState.shared.query.search = "en"
                DictionaryBrowserState.shared.openState = .tagsPanel(SampleLibrary.fixedID(5))
                fixture.show(.dictionary)
            },
            page("17i-dictionary-add", "Dictionary after Add word: the insertion row above the words holding a new spelling and its replacement, the header reading New word with Unsaved, one Cancel and the filled Save on Command-S") { fixture in
                DictionaryBrowserState.shared.query = DictionaryQuery()
                DictionaryBrowserState.shared.openState = .adding(word: "luma field", replacement: "LumaField")
                fixture.show(.dictionary)
            },
            page("18-dictionary-empty", "Dictionary with no words: the suggestions row with its short description and switch, and the empty state centered below it with Import dictionary Shift-Command-I, and the header leading with Add word Command-N") { fixture in
                DictionaryBrowserState.shared.query = DictionaryQuery()
                DictionaryBrowserState.shared.openState = .none
                fixture.show(.dictionary)
            },
            sheet("19-chat-window", "The separate chat window: one frame, the 44 point header over the history sidebar and the composer", width: 720, size: NSSize(width: 720, height: 202)) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {}).environment(\.meetingsTodayNow, fixture.todayNow))
            },
            sheet("19b-chat-window-conversation", "The separate chat window in a saved conversation: gray question pill, plain answer and the sidebar", width: 720, size: NSSize(width: 720, height: 472),
                  prepare: { fixture in fixture.openChatConversation() }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {}).environment(\.meetingsTodayNow, fixture.todayNow))
            },
            sheet("19c-chat-window-sidebar", "The separate chat window at 720 by 313 as a fresh draft with three saved chats in its sidebar: search row, day headings, two-line rows and the empty pane invitation", width: 720, size: NSSize(width: 720, height: 313),
                  prepare: { fixture in fixture.saveChats(SampleLibrary.chatQuestions.prefix(3), daysApart: 1) }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {}).environment(\.meetingsTodayNow, fixture.todayNow))
            },
            sheet("19d-chat-window-answering", "The separate chat window while an answer streams: the square Stop in place of Send", width: 720, size: NSSize(width: 720, height: 298),
                  prepare: { fixture in fixture.startAnswering() }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {}).environment(\.meetingsTodayNow, fixture.todayNow))
            }.opening { fixture, _ in
                // The send task dates its session with the wall clock until it returns, so the
                // fixture sets the fixed clock once more right before the capture.
                fixture.backdateOpenChats()
            },
            sheet("19e-chat-model-picker", "The chat window with the model picker open under the header's model chip: models grouped by provider with capability badges, the check on this chat's model and the key line",
                  width: 720, size: NSSize(width: 720, height: 620),
                  prepare: { fixture in fixture.connectChatProviders(); fixture.openChatConversation() }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {}).environment(\.meetingsTodayNow, fixture.todayNow))
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0.hasPrefix("chat.modelChip.") })
            },
            sheet("19f-chat-settings-docked", "A wide chat window with the chat settings panel docked at its trailing edge: model, thinking, creativity, instructions, meeting context and tools",
                  width: 1040, size: NSSize(width: 1040, height: 760),
                  prepare: { fixture in fixture.connectChatProviders(); fixture.openChatConversation() }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {})
                    .environment(\.chatSettingsRenderOpen, true)
                    .environment(\.meetingsTodayNow, fixture.todayNow))
            },
            sheet("19g-chat-settings-overlay", "The chat window at its default width with the chat settings panel over the conversation",
                  width: 720, size: NSSize(width: 720, height: 760),
                  prepare: { fixture in fixture.connectChatProviders(); fixture.openChatConversation() }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {})
                    .environment(\.chatSettingsRenderOpen, true)
                    .environment(\.meetingsTodayNow, fixture.todayNow))
            },
            sheet("19i-chat-skills-menu", "The chat window with the skills menu open under the header's sparkle: the first-run tip, the From your history group with a description line each, whole rows down to the More below line, and Manage skills at the foot",
                  width: 720, size: NSSize(width: 720, height: 760),
                  prepare: { fixture in fixture.addChatSkills() }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {}).environment(\.meetingsTodayNow, fixture.todayNow))
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0.hasPrefix("chat.skills.") })
            },
            sheet("19j-chat-skills-slash", "The chat window with /sum typed in the composer: the same groups filtered on title and description, the hidden Hiring template found by the search and marked Hidden",
                  width: 720, size: NSSize(width: 720, height: 620),
                  prepare: { fixture in fixture.addChatSkills(); fixture.openChatConversation() }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {})
                    .environment(\.chatRenderComposerDraft, "/sum")
                    .environment(\.meetingsTodayNow, fixture.todayNow))
            },
            sheet("19k-chat-skills-manager", "The Manage skills sheet: the In menu column, grouped reorderable rows with Hiring hidden and selected, the hidden explanation box, taller scrollable instructions and Duplicate to edit… with the editing rule",
                  width: 760, size: NSSize(width: 760, height: 600),
                  prepare: { fixture in fixture.addChatSkills() }) { fixture in
                AnyView(ChatSkillsManagerView(appState: fixture.controller.appState, controller: fixture.controller, onClose: {},
                                              initialSelection: "template-hiring"))
            },
            sheet("19l-chat-window-terminal", "The chat window in Terminal mode: the provider-led permanent notice, folder card, separate Link your entire meeting library card row, Start shell caption and the agent folder setup",
                  width: 720, size: NSSize(width: 720, height: 760),
                  prepare: { fixture in fixture.useTerminalFolderExamples() }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(mode: .terminal), onClose: {}, onToggle: {}).environment(\.meetingsTodayNow, fixture.todayNow))
            },
            sheet("19m-chat-window-terminal-private", "The chat window in Terminal mode with private mode on: the disabled message naming private mode first, under the same permanent notice",
                  width: 720, size: NSSize(width: 720, height: 760)) { fixture in
                fixture.appState.privateMode = true
                return AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(mode: .terminal), onClose: {}, onToggle: {}).environment(\.meetingsTodayNow, fixture.todayNow))
            },
            // Drawn at its fitting height, so a fixture that grows can never be cut off.
            sheet("19h-chat-answer-markdown", "A chat answer that uses every markdown block, drawn by the shared block parser", width: 640) { _ in
                AnyView(MeetingChatAnswerView(answer: SampleLibrary.fullMarkdownNotes, citations: []).padding(20)
                    .chatTheme(TranscriberTheme.metrics.chatElements))
            },
            page("21-insights", "Insights page: the overview row, four totals with their trends, Daily activity beside the dictation streak, the app and meeting type breakdowns and the start of Achievements") { $0.showInsights(InsightsBoardFixture.wide) },
            page("21b-insights-board-wide", "Insights at the approved Wide board 1440 by 1200: the one header bar with the chart glyph, Save image, Ask and Actions, the Overview row with the date range, period control, refresh and Copy summary, the four period totals with their trends, Daily activity with the Dictated switch, busiest day footer and active days, Dictation streaks with the numbered calendar, the app meter rows beside the Meetings by type donut, the Achievements tiles, the separate word chips, the All time row, the collapsed Curiosities row and the privacy note under the last card",
                 size: NSSize(width: 1440, height: 1200)) { $0.showInsights(InsightsBoardFixture.wide) },
            page("21c-insights-board-first-view", "Insights at the approved FirstView board 1440 by 900: the first viewport without scrolling under the same Wide figures",
                 size: NSSize(width: 1440, height: 900)) { $0.showInsights(InsightsBoardFixture.wide) },
            page("21d-insights-board-first-dictation", "Insights at the approved FirstDictation board 1440 by 900: the first dictation notice naming Notes and today, the single bar with the First dictation today footer, one day current and all-time best streaks, the one-line app row and every achievement still locked, with the meeting types, words, All time and Curiosities left out until there is more to show",
                 size: NSSize(width: 1440, height: 900)) { $0.showInsights(InsightsBoardFixture.firstDictation) },
            page("21e-insights-board-narrow", "Insights at the approved Narrow board 740 by 900: the 68 point rail, the period control beside Overview, four compact totals in two rows of two, the stacked Daily activity and Dictation streaks cards with the compact numbered calendar, and the breakdowns stacked below them",
                 size: NSSize(width: 740, height: 900)) { $0.showInsights(InsightsBoardFixture.wide) },
            page("21k-insights-meetings", "Insights opened on Meetings: Daily activity draws meetings per day in blue and violet beside the dictation streak",
                 size: NSSize(width: 1440, height: 900)) { $0.showInsights(InsightsBoardFixture.wide, section: .meetings) },
            page("21i-insights-first-use", "Before the first capture, Insights says No activity yet and offers Open Dictations and Start meeting, with Save image, Refresh and Copy summary disabled") { fixture in
                fixture.showInsights(InsightsBoardFixture.inactive(history: false))
                fixture.appState.achievements = []
            },
            page("21j-insights-quiet", "A quiet range offers Show all time and keeps period export disabled") { fixture in
                fixture.showInsights(InsightsBoardFixture.inactive(history: true))
            },
            page("21l-insights-range", "The Insights period pop-up open under its button, clear of the header bar, with 30 days checked among 7 days, 30 days, 90 days, 12 months and All time") {
                $0.showInsights(InsightsBoardFixture.wide)
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0 == "insights.range" })
            },
            page("21p-insights-narrow-full", "The whole narrow Insights page at 740 wide: the totals two by two, Daily activity, the streak card, the two breakdowns stacked at full width, Achievements in two columns and the lower sections down to the All time row, Curiosities and the privacy line",
                 size: NSSize(width: 740, height: 3000), scalesHeightWithZoom: true) { $0.showInsights(InsightsBoardFixture.wide) },
            insightsState("21m-insights-loading", "Insights on its first read: the overview row stays usable above the skeleton of the totals, the chart pair and the breakdowns") { _ in
                try await Task.sleep(for: .seconds(3_600))
                return InsightsBoardFixture.wide
            },
            insightsState("21n-insights-error", "A failed first read keeps the period in reach and offers Try again") { _ in throw CocoaError(.fileReadCorruptFile) },
            insightsState("21o-insights-selected", "A pinned day on Daily activity: its tooltip says Pinned, the other bars dim and the footer offers Clear selection",
                          pinned: InsightsBoardFixture.wide.dailyActivity[19].date) { _ in InsightsBoardFixture.wide },
            page("21f-insights-achievements", "Insights scrolled to Achievements at 1440 by 900: the eight track tiles with their coloured badges, unlock dates and tier titles, the two locked grey tiles with progress bars toward their first tier, and the unlocked count",
                 size: NSSize(width: 1440, height: 900)) { $0.showInsights(InsightsBoardFixture.wide, section: .achievements) },
            page("21s-insights-foot", "Insights scrolled to the end of the page: the All time row, the collapsed Curiosities row with its caret and the privacy note") { $0.showInsights(InsightsBoardFixture.wide) }
                .opening { _, window in scrollToEnd(window) },
            insightsState("21r-insights-hover", "A bar under the pointer on Daily activity: its date pill and tooltip, with the other bars dimmed",
                          hovered: 19) { _ in InsightsBoardFixture.wide },
            page("21d-insights-board-first-dictation-150", "The first dictation at 150 percent zoom", zoom: .percent150) { $0.showInsights(InsightsBoardFixture.firstDictation) },
            page("21q-insights-minimum-150", "Insights at 150 percent zoom on the 520 by 600 window: the header bar with Save image and Actions whole, and the overview row wrapped", size: NSSize(width: 520, height: 600), zoom: .percent150) { $0.showInsights(InsightsBoardFixture.wide) },
            page("21f-insights-achievements-150", "Insights scrolled to Achievements at 150 percent zoom", zoom: .percent150) { $0.showInsights(InsightsBoardFixture.wide, section: .achievements) },
            insightsState("21m-insights-loading-150", "The first read at 150 percent zoom", zoom: .percent150, size: window) { _ in
                try await Task.sleep(for: .seconds(3600))
                return InsightsBoardFixture.wide
            },
            insightsState("21n-insights-error-150", "A failed first read at 150 percent zoom", zoom: .percent150, size: window) { _ in throw CocoaError(.fileReadCorruptFile) },
            insightsState("21r-insights-hover-150", "A bar under the pointer at 150 percent zoom", hovered: 19, zoom: .percent150, size: window) { _ in InsightsBoardFixture.wide },
            sheet("21g-achievement-celebration", "The achievement celebration card: the large meetings badge with its ring toward the next tier, Achievement unlocked, 100 meetings captured, the next tier line and thank-you, the progress bar, six tier steps, the Star on GitHub and Buy Me a Coffee asks, and Later beside View in Insights", width: 0) { _ in
                let badge = Achievement(track: .meetings, count: 100, unlockedTiers: 3, unlocked: InsightsBoardFixture.now)
                return AnyView(AchievementCard(badge: badge, supportActions: [.githubStar, .buyMeCoffee], onSupport: { _ in },
                                               onDismiss: {}, onPrimary: {}, celebration: true))
            },
            sheet("21h-achievement-detail", "The achievement detail card opened from Insights: the streak badge, its tier label, title, unlock date and next tier line, the tier steps, the coffee ask left after a star was given, and Close beside Share image", width: 0) { _ in
                let badge = InsightsBoardFixture.achievements(InsightsBoardFixture.wide).first { $0.track == .streak }!
                return AnyView(AchievementCard(badge: badge, supportActions: [.buyMeCoffee], onSupport: { _ in },
                                               onDismiss: {}, onPrimary: {}))
            },
            page("22-shortcuts", "Shortcuts in the main window with its sidebar: search on top, every shortcut in one table grouped by area, the global ones with key-cap recorders and switches, the rest fixed") { $0.show(.shortcuts) },
            page("22b-shortcuts-recording", "Shortcuts in the main window with its sidebar, with the dictation shortcut recording, Control and Option held") { fixture in
                fixture.shortcutsPreview = ShortcutsRenderPreview(selection: "global-dictation", recording: .dictation, held: [.control, .option])
                fixture.show(.shortcuts)
            },
            page("22d-shortcuts-search", "Shortcuts in the main window with its sidebar, filtered by a search for \"meeting\": the filtered count, the matching rows with their availability column and no-results Clear search state") { fixture in
                fixture.shortcutsPreview = ShortcutsRenderPreview(query: "meeting")
                fixture.show(.shortcuts)
            },
            page("23-about", "About in the main window with its sidebar: the Settings page open on its About section with the side list of sections beside it") { $0.show(.about) },
            page("23h-sidebar-live-meeting", "Sidebar while a meeting records: the Start meeting button becomes the live pill, the meeting title over the red dot, Recording and the elapsed clock, which opens the live meeting, with Stop beside it, on the Insights page") { fixture in
                fixture.showInsights(InsightsBoardFixture.wide)
                fixture.startLiveCapture()
            },
            page("23p-sidebar-live-rail", "The 68 point rail while a meeting records: the red dot pill that opens the meeting above Stop",
                 size: NSSize(width: 740, height: 900)) { fixture in
                fixture.sidebarPresentation.update(isCompact: true)
                fixture.showInsights(InsightsBoardFixture.wide)
                fixture.startLiveCapture()
            },
            page("23q-sidebar-folded-parent", "A folded folder holding the selected Workshops folder: the closed parent rests on a quiet plate with a chevron between its name and its count, the sign that the open folder sits inside") { fixture in
                fixture.showFolderBrowser(.columns, folder: "Workshops")
                fixture.sidebarRenderState = SidebarRenderState(collapsedFolderIDs: Set(fixture.appState.folders.compactMap(\.parentID)))
            },
            page("23u-sidebar-focused-folder", "A sidebar folder holding the keyboard while the page stays in Workshops: the ring around Hiring and the grip in its empty disclosure slot, which opens the folder's panel") { fixture in
                fixture.showFolderBrowser(.columns, folder: "Workshops")
                fixture.sidebarRenderState = SidebarRenderState(focusedFolderID: fixture.folderID("Hiring"))
            },
            page("23r-sidebar-rename-duplicate", "Renaming a sidebar folder to a sibling's name: the outlined field stays open with Name already in use under it") { fixture in
                fixture.showFolderBrowser(.columns)
                let roots = fixture.appState.folders.filter { $0.parentID == nil }
                fixture.sidebarRenderState = SidebarRenderState(renamingFolderID: roots.first?.id, renamingText: roots.last?.name ?? "")
            },
            page("23s-sidebar-rename-empty", "Renaming a sidebar folder to nothing: the outlined field stays open on its dim Folder name placeholder with Enter a folder name under it") { fixture in
                fixture.showFolderBrowser(.columns)
                fixture.sidebarRenderState = SidebarRenderState(renamingFolderID: fixture.appState.folders.first?.id, renamingText: "")
            },
            page("23t-sidebar-folded-tree", "The whole folder tree folded while Workshops is open: the Meetings row takes the quiet plate, since the selected folder sits under it") { fixture in
                fixture.showFolderBrowser(.columns, folder: "Workshops")
                fixture.sidebarRenderState = SidebarRenderState(isTreeFolded: true)
            },
            page("23i-sidebar-drop", "Move a meeting into Hiring with a destination outline and label") { fixture in
                fixture.showFolderBrowser(.columns)
                // One selection, set in the fixture, so both zooms draw the same selected row
                // instead of following wherever the state sync leaves it.
                fixture.appState.selectedFolderID = fixture.folderID("Hiring")
                fixture.appState.folderDrag.source = .meeting(fixture.recordingMeetingID, from: nil)
                fixture.appState.folderDrag.target = fixture.appState.folders.first { $0.name == "Hiring" }?.id
            },
            page("23j-sidebar-reorder", "Reorder a folder with the grip visible and an insertion rule below a sibling") { fixture in
                fixture.showFolderBrowser(.columns)
                let roots = fixture.appState.folders.filter { $0.parentID == nil }
                if let first = roots.first {
                    fixture.appState.folderDrag.source = .folder(first.id)
                    fixture.appState.selectedFolderID = first.id
                }
                fixture.appState.folderDrag.target = roots.last?.id
            },
            page("23k-sidebar-blocked", "Reordering across parents is blocked with a dashed edge and explanation") { fixture in
                fixture.showFolderBrowser(.columns)
                if let first = fixture.appState.folders.first {
                    fixture.appState.folderDrag.source = .folder(first.id)
                }
                fixture.appState.folderDrag.target = fixture.appState.folders.first { $0.parentID != nil }?.id
            },
            page("23l-sidebar-moved", "A completed meeting move answers with a card under the search rows that offers Undo") { fixture in
                fixture.showFolderBrowser(.columns)
                fixture.appState.filingNotice = FilingNotice(title: "Moved to Design reviews",
                                                             message: "Quillet weekly sync is now in Design reviews.", failed: false) {}
            },
            page("23m-sidebar-failed", "A failed meeting move names the folder the meeting stayed in and offers Try again") { fixture in
                fixture.showFolderBrowser(.columns)
                fixture.appState.filingNotice = FilingNotice(title: "Couldn't move Quillet weekly sync",
                                                             message: "The meeting is still in Workshops.", failed: true) {}
            },
            page("23e-sidebar-settings-update", "Sidebar with an app update waiting: Chat and Terminal under App, then the Settings row on one line with the compact text-only Update badge beside it") { fixture in
                fixture.appState.sparkleUpdateStatus = .available(version: "9.9.9")
                fixture.showToday()
            },
            page("23f-settings-window-about-update", "About in the main window with its sidebar, opened from the sidebar Update badge: the About section open with its dot in the section navigation, the pane header and the single version block naming Version 9.9.9 available and Open updater") { fixture in
                fixture.appState.sparkleUpdateStatus = .available(version: "9.9.9")
                fixture.show(.about)
            },
            page("23g-settings-page", "Settings as a regular main window page in a window past the 1024 point threshold: the sidebar Settings row selected, the Settings header with Find, Ask and Actions, the full-width search header, the side list of sections on General and the General form in cards in the centred column") { fixture in
                fixture.appState.selectedSettingsPane = .general
                fixture.show(.settings)
            },
            page("23h-settings-page-wide", "Settings at the Settings-General Main board 1440 by 900: the side list of the eight sections on General, the full-width search header under the Settings header and the General form in cards in the 784 point column",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.appState.selectedSettingsPane = .general
                fixture.show(.settings)
            },
            page("23i-settings-page-wide-search", "Settings at the Settings-General Search board 1440 by 900: \"micro\" in the full-width search header, the side list counting the hits, the quoted query with its count, Go to setting and Clear hints, and the found row selected in its card",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.appState.selectedSettingsPane = .general
                fixture.listSearch = "micro"
                fixture.show(.settings)
            },
            page("23j-settings-page-wide-no-results", "Settings at the Settings-General NoResults board 1440 by 900: \"printer\" in the search header, 0 results with only the Clear hint, and No settings found with Clear search",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.appState.selectedSettingsPane = .general
                fixture.listSearch = "printer"
                fixture.show(.settings)
            },
            page("23k-settings-page-narrow", "Settings at the Settings-Narrow Header board 740 by 900: the 68 point rail, the eight equal header tabs on General under the Settings header, the full-width search below them and the General form in cards",
                 size: NSSize(width: 740, height: 900)) { fixture in
                fixture.appState.selectedSettingsPane = .general
                fixture.show(.settings)
            },
            page("23l-settings-page-narrow-search", "Settings at the Settings-Narrow Search board 740 by 900: \"micro\" in the full-width search under the header tabs, the hit counts on the tabs, the quoted query with its count and the found row selected in its card",
                 size: NSSize(width: 740, height: 900)) { fixture in
                fixture.appState.selectedSettingsPane = .general
                fixture.listSearch = "micro"
                fixture.show(.settings)
            },
            page("23m-settings-page-narrow-no-results", "Settings at the Settings-Narrow NoResults board 740 by 900: \"printer\" under the header tabs, 0 results with only the Clear hint, and No settings found with Clear search",
                 size: NSSize(width: 740, height: 900)) { fixture in
                fixture.appState.selectedSettingsPane = .general
                fixture.listSearch = "printer"
                fixture.show(.settings)
            },
            page("23n-settings-page-actions", "Settings at the Settings-Actions board 1440 by 900: the one Actions panel open below the Settings header with its filter field, Find in settings, the three zoom commands with their keys and the first sections with General checked, whole rows down to the More below line",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.appState.selectedSettingsPane = .general
                fixture.settingsActionsOpen = true
                fixture.show(.settings)
            },
            page("23o-settings-page-wide-loading", "Settings at the Settings-General Loading board 1440 by 900: the same side list and search header as the main board, the General title and the loading placeholder of a heading bar over a card of row bars for the first two groups",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.appState.selectedSettingsPane = .general
                fixture.settingsFormLoading = true
                fixture.show(.settings)
            },
            page("23p-settings-page-narrow-loading", "Settings at the Settings-Narrow Loading board 740 by 900: the header tabs and full-width search of the narrow board over the General title and the loading placeholder",
                 size: NSSize(width: 740, height: 900)) { fixture in
                fixture.appState.selectedSettingsPane = .general
                fixture.settingsFormLoading = true
                fixture.show(.settings)
            },
            settings("28c-settings-meetings-jump", "Settings page, Meetings section at the Meetings-Section board: the stable Meetings title with Jump to section open on the shared action panel, Recording checked as the current section") { fixture in
                fixture.appState.selectedSettingsPane = .meetings
                fixture.settingsMeetingsJump = "Recording"
                fixture.show(.settings)
            },
            // The notices sheet opens at its minimum size, as the About buttons present it.
            sheet("23b-about-notices", "All notices sheet from View notices, opened at the third-party notices: every entry with Show license at its right and hairlines between the rows", width: 620,
                  size: NSSize(width: 620, height: 520)) { _ in
                AnyView(AboutNoticesView(focus: .thirdParty))
            },
            sheet("23c-about-notices-license-open", "All notices sheet with the Apache 2.0 license text first, scrolled to the Inter entry with its full license text open and the current section named in the pinned header", width: 620,
                  size: NSSize(width: 620, height: 520)) { _ in
                AnyView(AboutNoticesView(focus: .acknowledgement("inter"), expandedNotices: ["fonts/OFL.txt"]))
            }.opening { _, window in
                // The entry stands near the end of a long list, and the sheet's own opening scroll
                // runs before this host has laid that list out.
                reveal("Inter by the Inter Project Authors", in: window)
            },
            sheet("23d-about-notices-model-terms", "All notices sheet from View terms, opened at the model terms", width: 620,
                  size: NSSize(width: 620, height: 520)) { _ in
                AnyView(AboutNoticesView(focus: .modelTerms))
            },
        ]
        let panes: [(SettingsPane, String)] = [
            (.general, "General"), (.dictation, "Dictations"), (.meetings, "Meetings"),
            (.appearance, "Appearance"), (.experimental, "Experimental"),
        ]
        for (index, entry) in panes.enumerated() {
            let number = String(format: "%02d", 26 + index)
            let state = entry.0 == .meetings
                ? "Settings page, Meetings section, with the calendar accounts card showing the fixture Google and Microsoft account rows, their Show boxes and editing consent, the connect buttons, the folded Microsoft Graph setup row, and the Mac calendars card"
                : entry.0 == .appearance
                    ? "Settings page, Appearance section, with the Themes section open on the Minimal tier showing the Midnight, Ink and Dusk theme tiles and their artwork thumbnails, the Overlay artwork quality control, and the Widgets section with its board and gallery"
                    : "Settings page, \(entry.1) section"
            shots.append(settings("\(number)-settings-\(entry.0.rawValue)", state) { fixture in
                fixture.appState.selectedSettingsPane = entry.0
                fixture.show(.settings)
            })
        }
        // The Provider pop-up lists fixed choices. The Microphone pop-up would list the input
        // devices of the Mac that draws the picture, which must not appear in a published render.
        shots.append(settings("27b-settings-dictation-provider-menu", "Settings page, Dictations section, with the Provider pop-up button opened as the app's own Menu panel: the chosen row over the trigger with its title lined up, the mark column on the chosen row, and the pop-ups of the column sharing one width") { fixture in
            fixture.appState.selectedSettingsPane = .dictation
            fixture.show(.settings)
        }.opening { fixture, window in
            fixture.openItemContextMenu(in: window, where: { $0 == "setting-dictation_provider" })
        })
        shots.append(settings("28b-settings-meetings-calendar-150", "Settings search at 150 percent zoom for the Calendar reminder on Meetings row", size: NSSize(width: 1410, height: 960), zoom: .percent150) { fixture in
            fixture.appState.selectedSettingsPane = .meetings
            fixture.listSearch = "reminder on meetings"
            fixture.show(.settings)
        })
        shots.append(settings("28c-settings-meetings-calendar", "Settings page, Meetings section searched for calendar, with the Calendar reminder on Meetings row") { fixture in
            fixture.appState.selectedSettingsPane = .meetings
            fixture.listSearch = "calendar"
            fixture.show(.settings)
        })
        shots.append(settings("26d-settings-search-floating", "Settings page searched for \"floating\": the hit count on the Appearance tab, the other tabs dimmed, the matching rows under their heading with the word tinted") { fixture in
            fixture.appState.selectedSettingsPane = .general
            fixture.listSearch = "floating"
            fixture.show(.settings)
        })
        shots.append(settings("26f-settings-search-shortcuts", "Settings page searched for \"quill\": the named header with the total and Return and Clear hints, source group headings with tab paths and counts, the first hit with its Review access recovery and readable model value, then the shortcut results with scope, availability and key caps") { fixture in
            fixture.appState.selectedSettingsPane = .general
            fixture.listSearch = "quill"
            fixture.show(.settings)
        })
        shots.append(settings("26e-settings-window-zoom", "Settings page at 125 percent zoom, its section navigation and content grown with the main window's zoom",
                              size: NSSize(width: settingsWindow.width * 1.25, height: settingsWindow.height * 1.25),
                              zoom: .percent125) { fixture in
            fixture.appState.selectedSettingsPane = .general
            fixture.show(.settings)
        })
        let categories: [(ModelsCategory, String)] = [
            (.dictation, "Dictation"), (.streaming, "Live meetings"), (.postProcessing, "Cleanup"),
            (.quill, "Quill"), (.cotypist, "Cotypist"),
        ]
        for (index, entry) in categories.enumerated() {
            let number = String(format: "%02d", 31 + index)
            // The first model of the category stays selected, so the details open as their own
            // view where the pane does not stand beside the list.
            let selection: ModelsListEntry.Kind?
            switch entry.0 {
            case .dictation: selection = .family(.parakeet)
            case .streaming: selection = .liveCaption
            case .postProcessing: selection = .postProcessor(Fixture.updatableCleanupID)
            case .quill: selection = .gemma(Gemma4LiteRTModel.e2b.rawValue, forQuill: true)
            case .cotypist: selection = nil
            }
            shots.append(modelsPage("\(number)-models-\(entry.0.rawValue.lowercased())",
                              "Models in the main window with its sidebar: every model in one list by category, the first \(entry.1) model in the pane",
                              preview: ModelsRenderPreview(showsDetails: true)) { fixture in
                fixture.showModels(entry.0, selecting: selection)
                // The Cleanup picture shows an up to date model, and 31c the one a build behind.
                if entry.0 == .postProcessing { fixture.appState.modelLibrary.latestCleanupReleases = [:] }
            })
        }
        shots += [
            modelsPage("31b-models-downloading", "Models in the main window with its sidebar, with the live caption model downloading: the percent in its row, the bar in the pane, \"Downloading 1 model\" and Pause on the action bar",
                       preview: ModelsRenderPreview(showsDetails: true)) { fixture in
                fixture.showModels(.streaming, selecting: .liveCaption)
                fixture.appState.modelLibrary.isLiveCaptionModelDownloaded = false
                fixture.appState.modelLibrary.isDownloadingLiveCaptionModel = true
                fixture.appState.modelLibrary.liveCaptionDownloadProgress = 0.42
                // The pane's fact line reads the download snapshot, so the fixture seeds one.
                fixture.appState.modelLibrary.downloadSnapshots[MeetingLiveCaptionModelStore.modelID] = ModelDownloadProgress(
                    modelID: MeetingLiveCaptionModelStore.modelID, phase: .downloading,
                    currentFile: "encoder/weights.bin", completedBytes: 0, totalBytes: nil,
                    currentFileCompletedBytes: 0, currentFileTotalBytes: nil,
                    bytesPerSecond: 12_400_000, estimatedSecondsRemaining: nil, retryCount: 0,
                    completedFileCount: 2, totalFileCount: 5, message: nil)
            },
            modelsPage("31c-models-update", "Models in the main window with its sidebar, with a cleanup model one build behind: Update in blue, the notice in the pane, Update on Return",
                       preview: ModelsRenderPreview(showsDetails: true)) { fixture in
                fixture.showModels(.postProcessing, selecting: .postProcessor(Fixture.updatableCleanupID))
            },
            modelsPage("31c-models-update-1410x690", "Models at 1410 by 690 with its sidebar, with a cleanup model one build behind: Update in blue, the notice in the pane, Update on Return",
                       size: NSSize(width: 1410, height: 690), preview: ModelsRenderPreview(showsDetails: true)) { fixture in
                fixture.showModels(.postProcessing, selecting: .postProcessor(Fixture.updatableCleanupID))
            },
            modelsPage("31e-models-action-panel", "Models in the main window with its sidebar, with the Settings page's one Actions panel open: the selected model's commands first, then the Models commands and Find in settings, whole rows down to the More below line",
                       preview: ModelsRenderPreview(showsDetails: true)) { fixture in
                fixture.showModels(.dictation, selecting: .family(.whisper))
                fixture.settingsActionsOpen = true
            },
            modelsPage("31g-models-status-column", "Models list in the main window with its sidebar, under a section bar with its own search and no second Actions button, with the fixed status column before the glyph: status, logo and name on one line in every section, each name whole, setting values as borderless chips and the size at the right, and one Core variant downloading so a percent stands in the status column",
                       preview: ModelsRenderPreview()) { fixture in
                fixture.showModels(.dictation, selecting: .family(.bodhanCore))
                // Every Core variant, so the row reads as downloading whichever one the page
                // selected, at a progress no other picture uses.
                for variant in BackendOption.bodhanFamily where BodhanModel(rawValue: variant.model)?.isCore == true {
                    fixture.appState.modelLibrary.downloadingModels.insert(variant.model)
                    fixture.appState.modelLibrary.downloadProgress[variant.model] = 0.5
                }
            },
            modelsPage("31h-models-language-chip-menu", "Models row in the main window with its sidebar, with the Language chip opened as the app's own Menu panel anchored under it: one radio list of the languages with the current value checked in the mark column",
                       preview: ModelsRenderPreview(showsDetails: true)) { fixture in
                fixture.showModels(.dictation, selecting: .family(.bodhanCore))
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0.hasPrefix("models.chip.") && $0.contains("bodhanCore") && $0.hasSuffix(".language") })
            },
            modelsPage("31h1-models-language-chip-menu-150-1410x960", "The Language chip menu at 150 percent zoom in the main window with its sidebar: a list longer than its panel ends in a fade and a caret",
                       size: NSSize(width: 1410, height: 960), zoom: .percent150, preview: ModelsRenderPreview(showsDetails: true)) { fixture in
                fixture.showModels(.dictation, selecting: .family(.bodhanCore))
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0.hasPrefix("models.chip.") && $0.contains("bodhanCore") && $0.hasSuffix(".language") })
            }.growingCanvas(),
            modelsPage("31i-models-precision-download-pane", "Models detail pane in the main window with its sidebar for Bodhan Flex: Language, Precision and Output each on their own line in one label column, the Language picker showing its value",
                       preview: ModelsRenderPreview(showsDetails: true)) { fixture in
                fixture.showModels(.dictation, selecting: .family(.bodhanFlex))
            },
            modelsPage("31k-models-chip-disabled", "Models row in the main window with its sidebar for Bodhan Core while its variant downloads: the percent in the status column and the Precision chip disabled in tertiary ink",
                       preview: ModelsRenderPreview(showsDetails: true)) { fixture in
                fixture.showModels(.dictation, selecting: .family(.bodhanCore))
                // Every Core variant, so the row's variant reads as downloading whichever one the
                // page selected.
                for variant in BackendOption.bodhanFamily where BodhanModel(rawValue: variant.model)?.isCore == true {
                    fixture.appState.modelLibrary.downloadingModels.insert(variant.model)
                    fixture.appState.modelLibrary.downloadProgress[variant.model] = 0.3
                }
            },
        ]
        shots += [
            page("23n-sidebar-move-picker", "A meeting's Move to folder page: the search field on top, then Unfiled, the full folder paths and New folder, with the current location omitted") { fixture in
                fixture.showFolderBrowser(.list)
                fixture.controller.openFolderBrowser(.all)
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: isMeetingRow, pick: .index(2), pushing: "move")
            },
            page("23o-sidebar-folder-actions", "Sidebar folder actions with sibling ordering and a disabled boundary") { fixture in
                fixture.showFolderBrowser(.columns)
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0.hasPrefix("sidebar-folder-") })
            },
            page("context-menu-meetings", "Meetings list with the third row's anchored item menu open below it, showing only the meeting actions") { fixture in
                fixture.showToday()
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: isMeetingRow, pick: .index(2))
            }.growingCanvas(),
            page("context-menu-today", "The next event's Today card with its anchored item menu open below it: the join, capture mode and calendar actions") { fixture in
                fixture.showToday()
                fixture.seedTodayEvents()
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0 == TodayOverviewBand.menuItemID(.event("fixture-today-0")) })
            }.growingCanvas(),
            page("context-menu-today-150", "The next event's Today card at 150 percent zoom with its item menu open: the row words, icons and heading are one size, the panel stands whole at its card and the ring follows the card's corner", size: NSSize(width: 1840, height: 1200), zoom: .percent150) { fixture in
                fixture.showToday()
                fixture.seedTodayEvents()
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0 == TodayOverviewBand.menuItemID(.event("fixture-today-0")) })
            },
            page("context-menu-people", "People list with a person row's anchored item menu open: Merge with its disabled reason, and whole rows down to the More below line") { fixture in
                fixture.show(.people)
                fixture.peopleSelection = (try? fixture.store.searchMeetingPeople(query: SampleLibrary.people[0]).first?.personID)
                    .flatMap { $0 }.map(PeopleListLogic.personItemID)
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0.hasPrefix("person:") })
            }.growingCanvas(),
            page("context-menu-dictionary", "Dictionary with a word row's anchored item menu open: edit, tags, match, duplicate, select and delete") { fixture in
                DictionaryBrowserState.shared.openState = .none
                fixture.show(.dictionary)
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { UUID(uuidString: $0) != nil })
            }.growingCanvas(),
            sheet("context-menu-chat", "The chat window with a saved chat's anchored item menu open below its history row", width: 720,
                  size: NSSize(width: 720, height: 600),
                  prepare: { fixture in fixture.saveChats(SampleLibrary.chatQuestions.prefix(3), daysApart: 1) }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {}).environment(\.meetingsTodayNow, fixture.todayNow))
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0.hasPrefix("chat:") })
            },
            page("context-menu-flipped", "The lowest meeting row in full view at the 520 point minimum window size, its item menu moved up and left to stay in view",
                 size: NSSize(width: DashboardWindowLayout.minimumContentWidth, height: DashboardWindowLayout.minimumContentHeight)) { fixture in
                fixture.showToday()
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: isMeetingRow, pick: .lowest)
            }.growingCanvas(),
        ]
        // Full-height pictures of the long pages, drawn from the same states as above.
        for shot in Array(shots) {
            let key = String(shot.name.dropFirst(3))
            guard let size = full(key) else { continue }
            var fullShot = ScreenshotReferenceRenderTests.Shot(name: shot.name + "-full", state: shot.state + ", the whole page", size: size, prepare: shot.prepare, view: shot.view)
            // The canvas grows with the zoom so both zooms show the form at the same column
            // width, and the height is measured from the page itself, so no static number cuts
            // the last row at either zoom.
            fullShot.growsCanvasWithZoom = true
            fullShot.measuresFullHeight = true
            shots.append(fullShot)
        }
        let onboardingSize = NSSize(width: 800, height: 560)
        let onboardingSnapshot = ModelDownloadProgress(
            modelID: BackendOption.parakeetUnified.model,
            phase: .downloading,
            currentFile: nil,
            completedBytes: 350_000_000,
            totalBytes: 565_000_000,
            currentFileCompletedBytes: 0,
            currentFileTotalBytes: nil,
            bytesPerSecond: 15_000_000,
            estimatedSecondsRemaining: 18,
            retryCount: 0,
            completedFileCount: 0,
            totalFileCount: 0,
            message: nil
        )
        var welcomeFixture = OnboardingRenderFixture()
        welcomeFixture.userName = "Avery"
        welcomeFixture.useCase = .dictationAndMeetings
        var modelFixture = OnboardingRenderFixture()
        modelFixture.userName = "Avery"
        modelFixture.useCase = .dictationAndMeetings
        modelFixture.backend = .parakeetUnified
        modelFixture.modelDownloadSnapshot = onboardingSnapshot
        modelFixture.modelReady = false
        var shortcutFixture = OnboardingRenderFixture()
        shortcutFixture.userName = "Avery"
        shortcutFixture.useCase = .dictationAndMeetings
        shortcutFixture.hotkey = .default
        shortcutFixture.pressedShortcutKeyCode = 61
        var accessFixture = OnboardingRenderFixture()
        accessFixture.userName = "Avery"
        accessFixture.useCase = .dictationAndMeetings
        // The rows the app itself lists for this choice, so the picture has as many as the page.
        accessFixture.permissionRowsOverride = OnboardingSetupState.permissionRows(
            for: .dictationAndMeetings, useCoreAudioTap: accessFixture.useCoreAudioTap,
            snapshot: OnboardingPermissionSnapshot(microphone: true, accessibility: true, inputMonitoring: true,
                                                   systemAudio: false, screenRecording: false))
        accessFixture.permissionContinueEnabled = true
        accessFixture.meetingStartChoice = .askMe
        var tryFixture = OnboardingRenderFixture()
        tryFixture.userName = "Avery"
        tryFixture.useCase = .dictationAndMeetings
        tryFixture.hotkey = .default
        tryFixture.practicePhase = .listening
        tryFixture.practiceElapsedSeconds = 4
        tryFixture.practiceTranscript = "Let’s move the Halvik design review to Friday"
        tryFixture.microphoneDeviceName = "MacBook Pro Microphone"
        tryFixture.waveformLevels = OnboardingSetupState.fixtureWaveformLevels()
        var doneFixture = OnboardingRenderFixture()
        doneFixture.userName = "Avery"
        doneFixture.useCase = .dictationAndMeetings
        doneFixture.backend = .parakeetUnified
        doneFixture.hotkey = .default
        doneFixture.modelReady = true
        var calendarFixture = OnboardingRenderFixture()
        calendarFixture.userName = "Avery"
        calendarFixture.useCase = .dictationAndMeetings
        let onboardingBoards: [(name: String, step: Int, state: String, fixture: OnboardingRenderFixture)] = [
            ("36-onboarding-welcome", OnboardingFlow.Step.welcome.rawValue, "Onboarding Welcome at 800 by 560: the Setup rail with the coral diamond mark and 1 of 8, the Welcome heading and full-width name field with Avery, and the four use-case cards with Dictation and Meetings selected", welcomeFixture),
            ("37-onboarding-model", OnboardingFlow.modelStep, "Onboarding Speech model at 800 by 560: the two compare cards with Parakeet Unified selected and Parakeet v3 beside it, and the real download block at 62 percent, 350 of 565 MB and about 18 seconds left", modelFixture),
            ("38-onboarding-shortcut", OnboardingFlow.Step.hotkey.rawValue, "Onboarding Shortcut at 800 by 560: the recording panel with the enlarged keyboard preview, Right Option pressed and named, Release to set this key and the Supported keys chips", shortcutFixture),
            ("39-onboarding-access", OnboardingFlow.permissionsStep, "Onboarding Permissions and Meetings at 800 by 560 with 4–5 of 8: the four permission rows of Dictation and Meetings, Microphone, Accessibility and Input Monitoring Allowed and System Audio Off with Allow access, and the Meeting setup card with Ask me selected", accessFixture),
            ("39b-onboarding-try", OnboardingFlow.dictationTestStep, "Onboarding Try it at 800 by 560: the practice card listening with 00:04, the MacBook Pro Microphone, the live coral waveform, the provisional Halvik sentence, the held Right Option cap and the discard notice", tryFixture),
            ("39d-onboarding-calendar", OnboardingFlow.calendarStep, "Onboarding Calendar at 800 by 560: the optional step before Finish while calendar access was never asked for", calendarFixture),
            ("39c-onboarding-done", OnboardingFlow.finishStep, "Onboarding Finish at 800 by 560: You’re ready, Avery, the Quick reference card with the four workflow shortcut rows and caps, one line that says Parakeet Unified is ready and which service writes summaries, with Choose, and the Open Meetings footer", doneFixture),
        ]
        for board in onboardingBoards {
            shots.append(.init(
                name: board.name,
                state: board.state,
                size: onboardingSize,
                prepare: { fixture in
                    // The Finish line names the summary service, so an earlier chat shot must not
                    // leak its provider into the fresh-install onboarding.
                    _ = fixture.controller.updateConfig { $0.meetingSummaryBackend = MeetingSummaryBackendOption.chatGPT.backend }
                },
                view: { fixture in
                    AnyView(OnboardingView(
                        controller: fixture.controller,
                        appState: fixture.appState,
                        initialStep: board.step,
                        initialUserName: board.fixture.userName,
                        initialUseCase: board.fixture.useCase,
                        fixture: board.fixture
                    ))
                },
                canvas: .sheet
            ))
        }
        shots += [
            sheet("40-sheet-meeting-templates", "Meeting templates sheet, no custom template yet", width: 0) { fixture in
                AnyView(MeetingTemplatesManagerView(appState: fixture.appState, controller: fixture.controller, onClose: {}))
            },
            sheet("41-sheet-cleanup-prompts", "Cleanup presets sheet, the built-in preset", width: 0) { fixture in
                AnyView(TranscriptCleanupPromptsManagerView(appState: fixture.appState, controller: fixture.controller, onClose: {}))
            },
            sheet("42-sheet-new-contact", "New contact sheet, empty", width: 0) { _ in
                AnyView(NewMeetingContactView(onCreated: { _ in }))
            },
            // The list loads after the first layout, so the sheet gets the height it settles at.
            sheet("43-sheet-speaker-assignment", "Name a speaker sheet, two namesakes told apart by meeting cue and an explicit choice", width: 300,
                  size: NSSize(width: 300, height: 300), prepare: { $0.seedSpeakerPickerBoard() }) { fixture in
                AnyView(MeetingSpeakerAssignmentView(
                    label: "Speaker 3",
                    currentPersonID: nil,
                    databaseURL: fixture.speakerPickerDatabaseURL ?? fixture.support.appendingPathComponent("transcriber.db"),
                    onChoose: { _ in },
                    onCancel: {},
                    initialExplicitPersonID: fixture.speakerPickerSelectedPersonID
                ))
            },
            sheet("44-sheet-granola-import", "Granola import sheet with the three scalable export steps and the footer actions", width: 0) { fixture in
                AnyView(GranolaImportView(controller: fixture.controller))
            },
            sheet("45-sheet-iphone-pairing", "iPhone pairing sheet with an invented code, waiting for the device and copied feedback", width: 0) { _ in
                AnyView(IPhoneBridgeQRCodeSheet(
                    deepLinkURL: URL(string: "transcriber://pair?code=FIXTURE")!,
                    isWaitingForDevice: true,
                    initialCopied: true
                ))
            },
            // The panel is a sheet of 620 points that grows with the zoom, and its canvas grows with it.
            sheet("46-panel-global-search", "Global search panel, nothing typed: All history before the first search", width: 620) { fixture in
                AnyView(GlobalSearchPanel(controller: fixture.controller, appState: fixture.appState)
                    .environment(\.meetingsTodayNow, SampleLibrary.base))
            },
            sheet("46b-panel-global-search-results", "Global search panel, one-line results for a typed word with shared title and excerpt highlights", width: 620) { fixture in
                AnyView(GlobalSearchPanel(controller: fixture.controller, appState: fixture.appState, initialText: "review")
                    .environment(\.meetingsTodayNow, SampleLibrary.base))
            },
            // The panel opens its action panel on appear, after a fitted picture would be measured,
            // so this shot takes the height the panel grows to: the search line, the panel and the bar.
            sheet("46c-panel-global-search-actions", "Global search panel, results with the bounded action panel open on the selected meeting and Search filters", width: 620,
                  size: NSSize(width: 620, height: 283)) { fixture in
                AnyView(GlobalSearchPanel(controller: fixture.controller, appState: fixture.appState, initialText: "review")
                    .environment(\.meetingsListOpenPanel, .actions)
                    .environment(\.meetingsTodayNow, SampleLibrary.base))
            },
            sheet("46d-panel-global-search-counts", "Global search panel: eight beta results with match counts, centred excerpts and the All kinds · By date trigger", width: 620,
                  prepare: { $0.seedBetaSearchNotes() }) { fixture in
                AnyView(GlobalSearchPanel(controller: fixture.controller, appState: fixture.appState, initialText: "beta")
                    .environment(\.meetingsTodayNow, SampleLibrary.base))
            },
            sheet("46e-panel-global-search-sort-matches", "Global search panel sorted by matches from the scope chip: All kinds · By matches and the most matches first", width: 620,
                  prepare: { $0.seedBetaSearchNotes() }) { fixture in
                AnyView(GlobalSearchPanel(controller: fixture.controller, appState: fixture.appState, initialText: "beta",
                                          initialSort: .matches)
                    .environment(\.meetingsTodayNow, SampleLibrary.base))
            },
            sheet("46f-panel-global-search-no-matches", "Global search panel, a word nothing holds: a shorter term is suggested", width: 620) { fixture in
                AnyView(GlobalSearchPanel(controller: fixture.controller, appState: fixture.appState, initialText: "zeppelin")
                    .environment(\.meetingsTodayNow, SampleLibrary.base))
            },
            sheet("47-sheet-speaker-backfill", "Review older meetings sheet, one meeting to review named by title, date and duration", width: 0,
                  prepare: { $0.seedReviewBoardCandidate() }) { fixture in
                AnyView(PeopleReviewSheetLayout(width: rem(560),
                                                minimumHeight: rem(PeopleReviewSheetLayout.minimumHeight),
                                                maximumHeight: rem(520)) {
                    SpeakerBackfillReviewView(controller: fixture.controller)
                })
            },
        ]
        shots += [
            page("57-templates-structured", "Templates page with two invented custom templates above the starters, the structured one open as a draft: Cancel and a disabled Save in the header, the icon button with its caret, the large title, Use for new meetings, Instructions and the Output layout as the formatted document it makes, with placeholder chips, Show as text and Insert placeholder") { fixture in
                fixture.seedTemplates()
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID)
                fixture.show(.templates)
            },
            page("57b-templates-validation-error", "Templates page editing the structured template with an unknown placeholder: Unsaved and the 1 error jump in the header, the validation notice naming the placeholder and its line with Remove line and Save disabled") { fixture in
                fixture.seedTemplates()
                var draft = MeetingTemplatesPageLogic.Draft(template: SampleLibrary.structuredTemplate)
                draft.skeleton += "\n## Follow-up owner\n{{owner}}\n"
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID, draft: draft)
                fixture.show(.templates)
            },
            // Drawn tall so the instructions, the layout and the sample result with its expanded instruction tail fit in one picture.
            page("57c-templates-preview", "Templates page with the structured template open, the sample result under the layout on Customer call with What is sent to the model expanded",
                 size: NSSize(width: window.width, height: 1800)) { fixture in
                fixture.seedTemplates()
                var draft = MeetingTemplatesPageLogic.Draft(template: SampleLibrary.structuredTemplate)
                draft.skeleton = draft.skeleton.trimmingCharacters(in: .whitespacesAndNewlines) + "\n"
                fixture.templatesRenderState = TemplatesPageRenderState(
                    selection: SampleLibrary.structuredTemplateID,
                    draft: draft,
                    previewFixtureID: "fixture-customer-call",
                    showInstructionTail: true
                )
                fixture.show(.templates)
            },
            page("57d-templates-empty", "Templates page with no custom templates: Import and New beside the Custom heading, the read-only starters and Create your first template in the detail pane, with a filled New template there and in the header") { fixture in
                fixture.show(.templates)
            },
            page("57e-templates-narrow", "Templates page in a narrow window: one column, the selected structured template draft under the Templates back link", size: narrow) { fixture in
                fixture.seedTemplates()
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID)
                fixture.show(.templates)
            },
            page("57f-templates-starter", "Templates page with the first built-in starter selected: the starter name in the header with New template and Duplicate to edit, Set as default beside the title, the read-only starter notice, the instructions as reading text, the layout as a read-only document and the sample result") { fixture in
                fixture.seedTemplates()
                fixture.templatesRenderState = TemplatesPageRenderState(selection: MeetingTemplates.builtIns[0].id)
                fixture.show(.templates)
            },
            // Drawn tall so the heading helper and the section outline of the preview fit in one picture.
            page("57g-templates-instructions-only", "Templates page editing the instruction-only template whose instructions hold level-two and level-three headings: the empty Output layout, the heading helper callout with its section count and the sample result listing the sections",
                 size: NSSize(width: window.width, height: 1300)) { fixture in
                fixture.seedTemplates()
                var draft = MeetingTemplatesPageLogic.Draft(template: SampleLibrary.promptOnlyTemplate)
                draft.prompt = SampleLibrary.headedTemplatePrompt
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.promptOnlyTemplateID, draft: draft)
                fixture.show(.templates)
            },
            page("57h-templates-repair", "Templates on the approved Repair board size: Unsaved, the 1 error jump, Cancel and a disabled Save in the header, the error notice naming Unknown placeholder {{owner}} · Line 12 with Remove line and the layout document marking the broken line",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.seedTemplates()
                var draft = MeetingTemplatesPageLogic.Draft(template: SampleLibrary.structuredTemplate)
                draft.skeleton = "# {{title}}\n{{date}} · {{attendees}}\n\n## Summary\n{{summary}}\n\n## Decisions\n{{decisions}}\n\n## Action items\n{{action_items}}\n{{owner}}"
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID, draft: draft)
                fixture.show(.templates)
            },
            page("57i-templates-preview", "Templates at 1440 by 900 scrolled to the sample result under the layout: the reading-type sample notes card captioned Sample meeting with title, date, avatar stack and names, Summary, numbered Decisions and Action items, and the collapsed What is sent to the model disclosure",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.seedTemplates()
                var draft = MeetingTemplatesPageLogic.Draft(template: SampleLibrary.structuredTemplate)
                draft.skeleton = draft.skeleton.trimmingCharacters(in: .whitespacesAndNewlines) + "\n"
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID,
                                                                        draft: draft,
                                                                        previewFixtureID: "fixture-planning-session")
                fixture.show(.templates)
            }.opening { _, window in
                // The card stands under the layout, below the fold of this window.
                reveal(MeetingTemplatesPageLogic.sampleResultTitle, in: window)
            },
        ]
        shots += [
            page("01z-meetings-browser-all", "Approved All meetings browser board at 1440 by 900: the sidebar, path bar, page actions, search row with Privacy and the date menu, the 268 point places column, the 632 point meeting column with title-first rows, the 344 point preview and the action bar",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.showFolderBrowser(.columns)
                fixture.controller.openFolderBrowser(.all)
                fixture.seedTodayEvents()
                fixture.startLiveCapture()
                fixture.browserRender?.selection = .meeting(fixture.recordingMeetingID)
            },
            page("01z1-meetings-browser-nested", "Approved Nested browser board at 1440 by 900: the 220 point ancestor columns, the 460 point active level in Workshops, the path through Client projects and Workshops and the preview with people chips and Notes",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.showFolderBrowser(.columns, folder: "Workshops")
                fixture.startLiveCapture()
            },
            page("01z2-meetings-browser-rail", "Approved narrow library board at 740 by 900: the 68 point icon rail, one meeting list without a places column beside the 243 point preview, List selected and the shortened path and action bar",
                 size: NSSize(width: 740, height: 900)) { fixture in
                fixture.sidebarPresentation.update(isCompact: true)
                fixture.showFolderBrowser()
                fixture.controller.openFolderBrowser(.all)
            },
            page("01z3-meetings-today-actions", "Today and Actions board at 1440 by 900: the Today band with its cards, the places column, the selected recording preview and the 330 point action panel with grouped sections",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.showFolderBrowser(.columns)
                fixture.controller.openFolderBrowser(.all)
                fixture.seedTodayEvents()
                fixture.startLiveCapture()
                fixture.browserRender?.selection = .meeting(fixture.recordingMeetingID)
                fixture.openPanel = .actions
            },
            page("01z4-meetings-search-matches", "Approved meeting search board at 1440 by 900: the search bar holding a query with the match total, the Unfiled path, title and subtitle highlights with per-item counts and the preview highlighting the title and Agenda",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.showFolderBrowser(.columns, folder: "Unfiled", query: "Quillet")
            },
            page("01z5-meetings-global-search", "Approved global search board at 1440 by 900: the global search panel over the preserved mounted browser draft, grouped Meetings and Dictations rows with highlighted titles, excerpts and dates, and the footer with results, Open meeting, Actions and Close",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.showFolderBrowser(.columns)
                fixture.controller.openFolderBrowser(.all)
                fixture.seedTodayEvents()
                fixture.startLiveCapture()
                fixture.browserRender?.selection = .meeting(fixture.recordingMeetingID)
                fixture.panelSearch = "Quillet"
                fixture.appState.globalSearchPresented = true
            },
        ]
        shots += [
            page("12g-people-1440", "People at 1440 by 900 under the header action bar: Meetings right-aligned in a fixed column, the first person folded out with each meeting date under Last met in the same type, the indent guide, the Show 4 more button, a hand-set email reading Manual and the next person's email being edited with its inline format error and the 1 error jump in the header",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                let people = fixture.seedPeopleShowMore()
                fixture.show(.people)
                fixture.peopleExpanded = people.first
                fixture.peopleSelection = people.second.map(PeopleListLogic.personItemID)
                // The edit opens on the stored address, so closing the shot changes nobody's email.
                fixture.peopleEdit = people.second.map {
                    PeopleInitialEdit(personID: $0, original: "", text: "jordan.vale@example",
                                      column: .email, error: MeetingPersonEmail.formatMessage)
                }
            },
            page("12h-people-email-unsaved", "People with a valid email typed for the second person: the header naming the person and Email with Unsaved, one Cancel and the filled Save on Command-S") { fixture in
                let people = fixture.seedPeopleShowMore()
                fixture.show(.people)
                fixture.peopleSelection = people.second.map(PeopleListLogic.personItemID)
                // The edit opens on the stored address, so closing the shot changes nobody's email.
                fixture.peopleEdit = people.second.map {
                    PeopleInitialEdit(personID: $0, original: "", text: "jordan.vale@example.com",
                                      column: .email, error: nil)
                }
            },
            page("57j-templates-1440", "Approved Templates-Clean Main board at 1440 by 900: Cancel, a bordered Save, Ask and Actions in the header, Import and New beside Custom, Starters read only, and the structured template centred under Custom template with the icon button and large title, the Use for new meetings row, Instructions and the Output layout document with its sample result under it",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.seedTemplates()
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID)
                fixture.show(.templates)
            },
            page("57k-templates-clean-edited", "Approved Templates-Clean Edited board at 1440 by 900: Templates / Unsaved and the filled Save in the header after a sentence was added to the instructions, which hold the caret",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.seedTemplates()
                var draft = MeetingTemplatesPageLogic.Draft(template: SampleLibrary.structuredTemplate)
                draft.prompt += " Flag open questions."
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID,
                                                                        draft: draft, focus: .instructions)
                fixture.show(.templates)
            },
            page("57l-templates-clean-insert", "Approved Templates-Clean Insert board at 1440 by 900: Insert placeholder open as the app's own Menu panel under its trigger, every placeholder in one plain list",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.seedTemplates()
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID)
                fixture.show(.templates)
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0 == "template-placeholder" })
            },
            page("57m-templates-clean-empty", "Approved Templates-Clean Empty board at 1440 by 900: a filled New template, Ask and Actions in the header, Import and New beside the empty Custom heading, the read-only starters and Create your first template with its filled New template centred in the detail",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.show(.templates)
            },
            page("57n-templates-clean-narrow", "Approved Templates-Clean Narrow board at 740 by 900: the 68 point rail, Cancel, Save, Ask and Actions in the one-line header, the Templates back link and the template draft at the full column width",
                 size: NSSize(width: 740, height: 900)) { fixture in
                fixture.sidebarPresentation.update(isCompact: true)
                fixture.seedTemplates()
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID)
                fixture.show(.templates)
            },
            page("57r-templates-min-error", "Templates at the 520 point minimum window with an unknown placeholder in the layout: the header keeps Templates, Unsaved and the 1 error jump whole on its first line, and Cancel, the waiting Save, Ask and Actions on a second",
                 size: NSSize(width: 520, height: 760)) { fixture in
                fixture.sidebarPresentation.update(isCompact: true)
                fixture.seedTemplates()
                var draft = MeetingTemplatesPageLogic.Draft(template: SampleLibrary.structuredTemplate)
                draft.skeleton += "\n## Follow-up owner\n{{owner}}\n"
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID, draft: draft)
                fixture.show(.templates)
            },
            page("57p-templates-clean-title-focus", "Approved Templates-Clean TitleFocus board at 1440 by 900: the title holding the caret inside the 2 point accent ring with its 2 point gap",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                // A caret draws its ring only after a key.
                TranscriberFocusModality.shared.setInput(.keyboard)
                fixture.seedTemplates()
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID,
                                                                        focus: .title)
                fixture.show(.templates)
            },
            page("57q-templates-leave", "Approved Templates-Leave board at 1440 by 900: an unsaved draft asked to open another template, the amber Leave this draft guard under the header naming the destination with Keep editing and Discard changes",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.seedTemplates()
                var draft = MeetingTemplatesPageLogic.Draft(template: SampleLibrary.structuredTemplate)
                draft.prompt += " Flag open questions."
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID,
                                                                        draft: draft,
                                                                        pendingSelection: SampleLibrary.promptOnlyTemplateID)
                fixture.show(.templates)
            },
        ]
        shots += NotchCatalog.shots()
        shots += NoticeCatalog.shots()
        // Every 57 page shot draws a page whose content can exceed its window, so it keeps the
        // bar room and draws the knob only where content is cut.
        return shots.map { $0.name.hasPrefix("57") ? withPageScrollBar($0) : $0 }
    }
}

// MARK: - 5. NOTCH AND FLOATING SURFACES
@MainActor
enum NotchCatalog {
    private static let notchInstruction = "Rewrite this paragraph in a friendlier tone"
    private static let notchReviewReason = "The paragraph changed while the edit was running."
    /// A part on the page ground. `actualSize` is for one that floats outside the window or draws
    /// at its own fixed size under the zoom, as the notch instruction preview does. Its zoom
    /// flag comes from the part, as in the app, so a missing one shows at 150 percent.
    private static func surface(_ name: String, _ state: String, width: CGFloat = 420, actualSize: Bool = false,
                                _ view: @escaping () -> AnyView) -> ScreenshotReferenceRenderTests.Shot {
        .init(name: name, state: state, fitWidth: width, view: { _ in
            AnyView(
                view()
                    .padding(actualSize ? 16 : rem(16))
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .background(TranscriberTheme.backgroundBase)
            )
        }, canvas: actualSize ? .actualSize : .sheet)
    }

    static func shots() -> [ScreenshotReferenceRenderTests.Shot] {
        [
            surface("48-notch-quill-listening", "Notch instruction preview from Settings, Quill listening: the Preview state trigger in the action panel beside Mode, the sample-only caption, the stage top anchor and Selected text", width: 732, actualSize: true) {
                AnyView(NotchInstructionPreview(accent: TranscriberTheme.accent))
            },
            surface("49-notch-live-instruction", "Notch, a spoken instruction in progress: the textSecondary spinner, the latest operation summary and the pinned Cancel, at the instruction width the controller gives the panel", width: 472, actualSize: true) {
                let request = "Rewrite this paragraph in a friendlier tone"
                let results = [NotchToolResult(ComputerUseTraceEvent(kind: "tool_result", title: "Tool result", body: "Replaced the paragraph", compactSummary: "Replaced the paragraph", status: "executed"))].compactMap { $0 }
                return AnyView(NotchLiveInstructionView(
                    instruction: request,
                    status: "Working",
                    appName: "Notes",
                    appIcon: nil,
                    accent: TranscriberTheme.accent,
                    toolResults: results,
                    onCollapse: {},
                    onCancel: {}
                )
                // The controller gives the panel its instruction width, so the shot frames it the
                // same way instead of understating the live width.
                .frame(width: NotchInstructionMetrics.instructionWidth,
                       height: NotchInstructionLayout.workingHeight(instruction: request, toolResults: results,
                                                                    width: NotchInstructionMetrics.instructionWidth)))
            },
            surface("50-notch-live-instruction-review", "Notch review state at the instruction width with the panel as high as its text: Notes header with quiet collapse chevron, the request, the amber Review needed lead line, the reason and Dismiss and Review in app grouped on one baseline", width: 472, actualSize: true) {
                AnyView(NotchLiveInstructionView(
                    instruction: notchInstruction,
                    status: notchReviewReason,
                    appName: "Notes",
                    appIcon: nil,
                    accent: TranscriberTheme.accent,
                    requiresReview: true,
                    outcome: .success,
                    onReview: {},
                    onCollapse: {},
                    onCancel: {}
                )
                .frame(width: NotchInstructionMetrics.instructionWidth,
                       height: NotchInstructionLayout.reviewHeight(instruction: notchInstruction, status: notchReviewReason,
                                                                   width: NotchInstructionMetrics.instructionWidth)))
            },
            surface("51-recording-indicator-styles", "Recording indicator style picker at 560 by 638: the Recording indicator title, shared Style, At rest and Recording headers and three full-width radio rows with dark preview fields and Classic selected", width: 560) {
                AnyView(RecordingIndicatorStylePicker(selection: .classic, onSelect: { _ in })
                    .frame(width: rem(528), height: rem(606), alignment: .topLeading))
            },
            .init(name: "52-quill-answer",
                  state: "Quill answer panel, 368 points wide on the page ground with its lower corners clear: the question, the content-fitted answer, Copy with inline Copied feedback on the left and the labelled New conversation control apart from the bordered Follow up capsule",
                  size: NSSize(width: 500, height: 290),
                  view: { _ in
                let answer = "The beta ships on Friday to the design partners, and the old export path stays until the migration finishes."
                let question = "What did we decide about the beta?"
                let natural = QuillAssistantLayout.contentHeight(answer: answer, question: question, width: 368)
                let panelHeight = QuillAssistantLayout.height(contentHeight: natural)
                return AnyView(
                    ZStack(alignment: .top) {
                        TranscriberTheme.backgroundBase
                        QuillAssistantView(
                            answer: answer,
                            question: question,
                            contentHeight: max(1, panelHeight - QuillAssistantLayout.chromeHeight),
                            onFollowUp: {},
                            onDismiss: {}
                        )
                        .frame(width: 368)
                    }
                    .frame(width: 500, height: 290)
                )
            }, canvas: .actualSize),
        ]
    }
}

// MARK: - 5b. CALL-END NOTICES
/// The call-end notices are AppKit panels; their content views come from the same builder
/// the controller shows, hosted in a fixed frame so the picture shows the real card.
@MainActor
enum NoticeCatalog {
    private static let singleSize = NSSize(width: 552, height: 110)
    private static let pairSize = NSSize(width: 552, height: 196)

    private static func countdownPreview(remaining: Int) -> MeetingNotificationCardPreview {
        let state = MeetingCountdownNoticeState(totalSeconds: 10, remainingSeconds: remaining)
        let model = TranscriberCallNoticeLogic.countdownModel(remainingSeconds: remaining, totalSeconds: 10, showsClose: false)
        return MeetingNotificationCardPreview(
            title: state.title,
            subtitle: state.subtitle,
            primaryActionLabel: state.primaryActionLabel,
            secondaryActionLabel: state.secondaryActionLabel,
            platform: .slack,
            titleColorHex: state.isFinal ? TranscriberTheme.warningTextHex : TranscriberTheme.textPrimaryHex,
            progressColorHex: state.isFinal ? TranscriberTheme.warningTextHex : TranscriberTheme.infoHex,
            progressFraction: MeetingNotificationController.countdownProgressFraction(remaining: remaining, total: 10),
            showsCloseButton: false,
            notice: model
        )
    }

    private static func undoPreview() -> MeetingNotificationCardPreview {
        let stopAt = Date(timeIntervalSince1970: 1_800_000_000)
        let notice = MeetingPostStopUndoNotice(stopAt: stopAt, shownAt: stopAt)
        let model = TranscriberCallNoticeLogic.undoModel(remainingSeconds: notice.remainingSeconds(at: stopAt))
        return MeetingNotificationCardPreview(
            title: notice.title,
            subtitle: notice.subtitle,
            primaryActionLabel: notice.actionLabel,
            secondaryActionLabel: nil,
            platform: .slack,
            notice: model
        )
    }

    private static let signalLostPreview: MeetingNotificationCardPreview = {
        let model = TranscriberCallNoticeLogic.advisoryModel()
        return MeetingNotificationCardPreview(
            title: model.title,
            subtitle: model.message,
            primaryActionLabel: model.primaryActionLabel ?? "",
            secondaryActionLabel: nil,
            platform: .slack,
            notice: model
        )
    }()

    private static func naturalSize(_ preview: MeetingNotificationCardPreview) -> NSSize {
        MeetingNotificationController.previewCard(preview).frame.size
    }

    private static func hosted(_ preview: MeetingNotificationCardPreview) -> some View {
        let size = naturalSize(preview)
        return AppKitNoticeHost(preview: preview)
            .frame(width: size.width, height: size.height)
    }

    private static func shot(
        _ name: String,
        _ state: String,
        size: NSSize,
        _ content: @escaping () -> AnyView
    ) -> ScreenshotReferenceRenderTests.Shot {
        .init(name: name, state: state, size: size, view: { _ in
            AnyView(
                ZStack {
                    TranscriberTheme.backgroundBase
                    content()
                }
                .frame(width: size.width, height: size.height)
            )
        }, canvas: .actualSize)
    }

    static func shots() -> [ScreenshotReferenceRenderTests.Shot] {
        let counting = countdownPreview(remaining: 10)
        let final = countdownPreview(remaining: 1)
        let undo = undoPreview()
        return [
            shot(
                "58-notice-call-end-countdown",
                "Call-end countdown notice while counting: 10 seconds left, Keep recording and Stop now, no close button",
                size: singleSize
            ) {
                AnyView(hosted(counting))
            },
            shot(
                "58b-notice-call-end-countdown-final",
                "Call-end countdown notice in its final seconds: 1 second left, the title and progress bar in warning amber, no close button",
                size: singleSize
            ) {
                AnyView(hosted(final))
            },
            shot(
                "58c-notice-call-end-undo",
                "Post-stop Undo notice: Meeting stopped with its remaining time and Undo in one row, and no close control at rest",
                size: singleSize
            ) {
                AnyView(hosted(undo))
            },
            shot(
                "58d-notice-call-end-signal-lost",
                "Both call notices under each other: the countdown with its timed strip, Stop now and Keep recording and no close control, and the advisory Meeting signal lost notice with Stop recording in the same row and no close control at rest",
                size: pairSize
            ) {
                AnyView(
                    VStack(alignment: .leading, spacing: 16) {
                        hosted(counting)
                        hosted(signalLostPreview)
                    }
                )
            },
        ]
    }
}

struct AppKitNoticeHost: NSViewRepresentable {
    let preview: MeetingNotificationCardPreview

    /// AppKit passes no SwiftUI settings on, so the shared notice takes the forced state here.
    func makeNSView(context: Context) -> NSView {
        guard let notice = preview.notice, let forced = context.environment.transcriberForcedInteractionState else {
            return MeetingNotificationController.previewCard(preview)
        }
        return NSHostingView(rootView: TranscriberCallNotice(model: notice)
            .environment(\.transcriberForcedInteractionState, forced))
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

// MARK: - 6. COMPONENTS
/// The search bar needs a focus binding, so the gallery hosts it in a small stateful view.
private struct GallerySearchBar: View {
    @FocusState private var focused: Bool
    @State private var text = "launch"
    /// The count the bar shows. A gallery that draws rows passes the count its rows draw, so the
    /// bar never claims more matches than the picture lists.
    var count = "3 matches"

    var body: some View {
        TranscriberSearchBar("Search meetings…", text: $text, isFocused: $focused,
                        count: count, accessibilityIdentifier: "gallery.search") {
            TranscriberScopeChipLabel(title: "All meetings").transcriberScopeChip()
        }
    }
}

@MainActor
private struct GalleryKeyedSegments: View {
    @State private var selection = "Notes"
    var body: some View {
        TranscriberSegmentedControl(options: ["Notes", "Transcript"], selection: $selection,
                               accessibilityLabel: "Pane", style: .keyed, title: { $0 },
                               shortcut: { $0 == "Notes" ? TranscriberShortcut(key: .character("1"), .command) : TranscriberShortcut("2", .command) })
    }
}

@MainActor
private struct GalleryUnderlineTabs: View {
    @State private var selection = "Notes"
    var body: some View {
        // The real tab words of the meeting page and the real Notes key, so the gallery teaches
        // the same tabs and the same cap the page draws.
        TranscriberUnderlineTabs(options: ["Notes", "Transcript", "People", "Action items"], selection: $selection,
                            accessibilityLabel: "Meeting tabs", title: { $0 },
                            shortcut: { $0 == "Notes" ? MeetingDetailShortcuts.notes : nil })
    }
}

@MainActor
private struct GalleryToolbarTabs: View {
    @State private var selection = "general"

    private func tabs(distributesWidth: Bool = false, showsSelection: Bool = true) -> some View {
        TranscriberToolbarTabs(tabs: [
            TranscriberToolbarTab(id: "general", title: "General", symbol: "gear"),
            // The Meetings tab carries the symbol of its real SettingsTab, the speaking person.
            TranscriberToolbarTab(id: "meetings", title: "Meetings", symbol: SettingsTab.meetings.symbol, badge: .count(3)),
            TranscriberToolbarTab(id: "dictation", title: "Dictation", symbol: "microphone", badge: .dot(accessibilityLabel: "Update available")),
        ], selection: $selection, accessibilityLabel: "Settings tabs",
            distributesWidth: distributesWidth, showsSelection: showsSelection)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            tabs()
            tabs(distributesWidth: true)
            tabs(distributesWidth: true, showsSelection: false)
        }
    }
}

@MainActor
private struct GallerySteppedSlider: View {
    @State private var selection: String? = "medium"
    @State private var creativity: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: rem(16)) {
            TranscriberSteppedSlider(label: "Effort", steps: [
                .init(value: "low", title: "Low"),
                .init(value: "medium", title: "Medium"),
                .init(value: "high", title: "High"),
            ], selection: $selection)
            TranscriberSteppedSlider(label: "Creativity", steps: [
                .init(value: "low", title: "Low"),
                .init(value: "medium", title: "Medium"),
                .init(value: "high", title: "High"),
            ], selection: $creativity, unsetTitle: "Provider default")
        }
    }
}

@MainActor
private struct GalleryPopUpButton: View {
    var body: some View {
        HStack(spacing: rem(12)) {
            TranscriberPopUpButton(itemID: "gallery-popup", label: "Language",
                              choices: [TranscriberAction(id: "en", title: "English", symbol: ""), TranscriberAction(id: "nl", title: "Dutch", symbol: "")],
                              selectedIndex: 0, width: 140, onSelect: { _ in })
            TranscriberPopUpButton(itemID: "gallery-popup-disabled", label: "Disabled",
                              choices: [TranscriberAction(id: "a", title: "Unavailable", symbol: "")], selectedIndex: 0, width: 140,
                              isEnabled: false, onSelect: { _ in })
        }
    }
}

private struct GalleryTile: Identifiable {
    let id: String
    let title: String
}

@MainActor
private struct GalleryTileGrid: View {
    @State private var selection: String? = "b"
    private let items = [GalleryTile(id: "a", title: "Dailies"), GalleryTile(id: "b", title: "Clients"), GalleryTile(id: "c", title: "Team")]
    var body: some View {
        TranscriberTileGrid(items: items, selection: $selection, columns: 3, itemWidth: 120,
                       accessibilityLabel: { $0.title },
                       media: { item, _ in
                           RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                               .fill(TranscriberTheme.listIron)
                               .frame(height: rem(70))
                       },
                       label: { item, _ in Text(item.title).font(TranscriberTheme.callout()) },
                       meta: { _, _ in Text("2 meetings").font(TranscriberTheme.metadata()) },
                       onOpen: { _ in })
    }
}

@MainActor
private struct GalleryDateField: View {
    @State private var date = Date(timeIntervalSince1970: 1_760_000_000)
    var body: some View {
        VStack(alignment: .leading, spacing: rem(12)) {
            TranscriberDateField(itemID: "gallery-date", label: "Start date", selection: $date, width: 150,
                            display: .weekday,
                            locale: Locale(identifier: "en_150"), now: { Date(timeIntervalSince1970: 1_760_000_000) })
            TranscriberDateField(itemID: "gallery-date-wide", label: "End date", selection: $date, fillsWidth: true,
                            display: .weekday,
                            locale: Locale(identifier: "en_150"), now: { Date(timeIntervalSince1970: 1_760_000_000) })
                .frame(width: rem(320))
            TranscriberDateFieldStateGallery(date: date, locale: Locale(identifier: "en_150"))
        }
    }
}

@MainActor
private struct GalleryCalendarPanel: View {
    @State private var model = TranscriberDatePickerModel(selection: Date(timeIntervalSince1970: 1_760_000_000),
                                                     locale: Locale(identifier: "en_150"),
                                                     now: { Date(timeIntervalSince1970: 1_760_000_000) })
    var body: some View {
        TranscriberCalendarPanelView(model: model)
            .padding(TranscriberTheme.spacing12)
            .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
    }
}

@MainActor
private struct GallerySidebarOverlay: View {
    let fixture: Fixture

    /// The height the app window's titlebar takes. The render window is borderless and reports no
    /// safe area, so the gallery names the standard titlebar height and the panel starts below it
    /// as it does in the app window.
    private static let titlebarHeight: CGFloat = 28

    var body: some View {
        ZStack(alignment: .leading) {
            HStack(spacing: 0) {
                TranscriberTheme.backgroundDeep
                    .frame(width: rem(68))
                Rectangle()
                    .fill(TranscriberTheme.listHairline)
                    .frame(width: TranscriberTheme.hairline)
                page
            }
            DashboardSidebarOverlay(isOpen: true, titlebarHeight: Self.titlebarHeight,
                                    protectedWidth: rem(DashboardWindowLayout.sidebarWidth), onDismiss: { _ in }) {
                SidebarView(appState: fixture.appState, controller: fixture.controller,
                            isOverlay: true, onToggleCollapsed: {},
                            surface: TranscriberTheme.backgroundRaised)
            }
        }
        .frame(width: rem(600), height: rem(720))
        .background(TranscriberTheme.backgroundBase)
    }

    /// The page behind the overlay, so the scrim dims a page rather than an empty ground.
    private var page: some View {
        VStack(alignment: .leading, spacing: 0) {
            TranscriberActionBar(title: "Meetings", detail: "8 meetings", primaryLabel: "Open meeting", onAsk: {}, onActions: {})
            ForEach(["Quillet beta review", "Launch readiness review", "Design review"], id: \.self) { title in
                TranscriberListRow(icon: .symbol("waveform"), title: title, isSelected: false, onSelect: {}, onActivate: {})
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(TranscriberTheme.backgroundBase)
    }
}

private struct GalleryKeepsActualSizeKey: EnvironmentKey {
    static let defaultValue = false
}

private extension EnvironmentValues {
    /// True in a gallery of a floating surface, whose captions do not follow the zoom either.
    var galleryKeepsActualSize: Bool {
        get { self[GalleryKeepsActualSizeKey.self] }
        set { self[GalleryKeepsActualSizeKey.self] = newValue }
    }
}

@MainActor
enum ComponentCatalog {
    private static let forcedStates: [TranscriberForcedInteractionState] = [.rest, .hover, .pressed, .focused, .disabled, .selected]

    private static func stateName(_ state: TranscriberForcedInteractionState) -> String {
        switch state {
        case .rest: return "rest"
        case .hover: return "hover"
        case .pressed: return "pressed"
        case .focused: return "focused"
        case .disabled: return "disabled"
        case .selected: return "selected"
        }
    }

    /// One control in its six states, each as wide as its own words. The states take two lines
    /// when one is too narrow, so no word breaks and no state leaves the picture.
    private static func forcedRow<Content: View>(_ label: String,
                                                  @ViewBuilder _ content: @escaping () -> Content) -> AnyView {
        func cells(_ states: ArraySlice<TranscriberForcedInteractionState>) -> some View {
            HStack(alignment: .top, spacing: rem(16)) {
                ForEach(states, id: \.self) { state in
                    VStack(alignment: .leading, spacing: rem(6)) {
                        Text(stateName(state))
                            .font(.system(size: rem(10), design: .monospaced))
                            .foregroundStyle(TranscriberTheme.textTertiary)
                        content()
                            .environment(\.transcriberForcedInteractionState, state)
                    }
                    .fixedSize()
                }
            }
        }
        return AnyView(ViewThatFits(in: .horizontal) {
            cells(forcedStates[...])
            VStack(alignment: .leading, spacing: rem(12)) {
                cells(forcedStates.prefix(3))
                cells(forcedStates.suffix(3))
            }
        }
        .accessibilityLabel(label))
    }

    /// A full-width part in its six states, one under the other.
    private static func forcedList<Content: View>(@ViewBuilder _ content: @escaping () -> Content) -> some View {
        ForEach(forcedStates, id: \.self) { state in
            row(stateName(state)) { content().environment(\.transcriberForcedInteractionState, state) }
        }
    }

    /// The switch cell of the states row. Rest draws the switch off and every other state on,
    /// so the row proves six states where an always-on switch drew rest and selected alike.
    /// The switch style and its tokens are unchanged.
    private struct ForcedSwitchCell: View {
        @Environment(\.transcriberForcedInteractionState) private var forced

        var body: some View {
            Toggle("", isOn: .constant(forced != .rest)).labelsHidden().toggleStyle(.transcriberSwitch)
        }
    }

    /// One labeled state of a component, the label in a narrow column on the left.
    private struct StateRow<Content: View>: View {
        let label: String
        @ViewBuilder let content: Content
        @Environment(\.galleryKeepsActualSize) private var keepsActualSize
        private var m: TranscriberMetrics { keepsActualSize ? .fixed : .live }

        var body: some View {
            HStack(alignment: .center, spacing: m.rem(16)) {
                Text(label)
                    .font(.system(size: m.rem(11), design: .monospaced))
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .frame(width: m.rem(150), alignment: .leading)
                content
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    /// A gallery on the page ground. It grows with the zoom, its margins and captions too, so its
    /// picture at 150 percent is the one at 100 percent times one and a half. `actualSize` is for a
    /// surface that floats outside the window: it sets no zoom flag, the part has to do that itself.
    /// A focus ring stands up to 6 points outside its control, so it may enter the margin of 20.
    private static func gallery(_ name: String, _ state: String, width: CGFloat = 900, actualSize: Bool = false,
                                _ rows: @escaping (Fixture) -> AnyView) -> ScreenshotReferenceRenderTests.Shot {
        .init(name: name, state: state, fitWidth: width, view: { fixture in
            AnyView(
                rows(fixture)
                    .padding(actualSize ? 20 : rem(20))
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .background(TranscriberTheme.backgroundBase)
                    .environment(\.galleryKeepsActualSize, actualSize)
            )
        }, canvas: actualSize ? .actualSize : .sheet, clearMargin: 14)
    }

    /// The shot drawn with Increase Contrast, whatever this Mac is set to.
    private static func increasedContrast(_ shot: ScreenshotReferenceRenderTests.Shot) -> ScreenshotReferenceRenderTests.Shot {
        var shot = shot
        shot.terms.increasesContrast = true
        return shot
    }

    /// The three plates behind a keyboard list row, shared by the plain gallery and its
    /// Increase Contrast twin so both draw the same rows.
    private static var selectionPlateRows: some View {
        VStack(alignment: .leading, spacing: rem(10)) {
            row("rest") { ZStack(alignment: .leading) { TranscriberSelectionPlate(isSelected: false); Text("Rest").font(TranscriberTheme.callout()).foregroundStyle(TranscriberTheme.textPrimary).padding(.horizontal, rem(10)) }.frame(width: rem(240), height: rem(32), alignment: .leading) }
            row("hover") { ZStack(alignment: .leading) { TranscriberSelectionPlate(isSelected: false, isHovering: true); Text("Hover").font(TranscriberTheme.callout()).foregroundStyle(TranscriberTheme.textPrimary).padding(.horizontal, rem(10)) }.frame(width: rem(240), height: rem(32), alignment: .leading) }
            row("selected") { ZStack(alignment: .leading) { TranscriberSelectionPlate(isSelected: true); Text("Selected").font(TranscriberTheme.callout()).foregroundStyle(TranscriberTheme.textPrimary).padding(.horizontal, rem(10)) }.frame(width: rem(240), height: rem(32), alignment: .leading) }
        }
    }

    private static func row(_ label: String, @ViewBuilder _ content: () -> some View) -> some View {
        StateRow(label: label, content: content)
    }

    /// One capsule at two pixels for each point, close enough to judge the ends of its edge.
    private static var capsuleDetail: ScreenshotReferenceRenderTests.Shot {
        var shot = gallery("button-capsule-2x", "A capsule button at rest and focused, at two pixels for each point, for the ends of its edge", width: 420) { _ in
            AnyView(HStack(spacing: rem(24)) {
                Button {} label: { TranscriberButtonLabel("Capsule") }.buttonStyle(.transcriber(.secondary, shape: .capsule))
                Button {} label: { TranscriberButtonLabel("Capsule") }.buttonStyle(.transcriber(.secondary, shape: .capsule))
                    .environment(\.transcriberForcedInteractionState, .focused)
            })
        }
        shot.terms.density = 2
        return shot
    }

    /// One trigger face behind the shared scope chip label, which dims with the control, so the
    /// disabled column of the gallery proves the dimming a real disabled trigger shows.
    private static func triggerSample(_ face: TranscriberTriggerFace, isOpen: Bool = false) -> some View {
        TranscriberScopeChipLabel(title: "English")
            .padding(.horizontal, TranscriberTheme.spacing8)
            .padding(.vertical, TranscriberTheme.spacing4)
            .transcriberTriggerChrome(face, isOpen: isOpen, isFocused: false)
    }

    /// One labeled footer sample, drawn full width under its label.
    private static func footerSample<Footer: View>(_ label: String, @ViewBuilder _ footer: () -> Footer) -> some View {
        VStack(alignment: .leading, spacing: rem(4)) {
            Text(label)
                .font(TranscriberTheme.metadata())
                .foregroundStyle(TranscriberTheme.textTertiary)
            footer()
        }
    }

    /// The Today band at band width with one live card and one upcoming card, including the
    /// capture mode control beside the action row, so a render page shows the row states with a
    /// forced control state the screenshot harness cannot hover.
    private static let todayActionBandWidth: CGFloat = 754

    /// The Dictionary page's words for a filter that leaves no word, read from the page's own
    /// logic with one word in the library, so the detail names it.
    private static var filterEmptyCopy: DictionaryListLogic.NothingFound {
        var query = DictionaryQuery()
        query.tag = .untagged
        return DictionaryListLogic.nothingFound(query: query, total: 1)
    }

    /// A short list of places for the carets of the path bar pictures.
    private static func pathMenu(_ crumb: FolderBrowserCrumb) -> [TranscriberActionSection] {
        [TranscriberActionSection(id: "places", title: crumb.title, actions: [
            TranscriberAction(id: "open", title: "Open \(crumb.title)", symbol: crumb.symbol),
        ])]
    }

    private static func todayActionBand(forced: TranscriberForcedInteractionState?, isRecordingActive: Bool = true) -> AnyView {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 10, minute: 30))!
        let liveStart = calendar.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 10, minute: 15))!
        let upcomingStart = calendar.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 11))!
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        let live = MeetingRecord(id: 1, title: "Weekly standup", startTime: formatter.string(from: liveStart),
                                 durationSeconds: 1_800, rawTranscript: "", formattedNotes: "", wordCount: 0,
                                 folderID: nil, calendarEventID: nil, status: .recording)
        let upcoming = UnifiedCalendarEvent(id: "fixture-event", title: "Lantern review", startDate: upcomingStart,
                                            endDate: upcomingStart.addingTimeInterval(1_800), isAllDay: false,
                                            source: .eventKit,
                                            meetingURL: URL(string: "https://meet.example.com/fixture"))
        let overview = TodayOverviewLogic.overview(meetings: [live], upcoming: [upcoming], now: now, calendar: calendar)
        let band = TodayOverviewBand(
            overview: overview,
            now: now,
            selection: nil,
            recordingID: isRecordingActive ? live.id : nil,
            columns: TodayOverviewBand.columns(forWidth: rem(todayActionBandWidth)),
            rowAction: { (card: TodayCard) -> TodayCardRowAction? in
                TodayCardActionLogic.resolve(kind: card.kind, hasMeetingURL: card.event?.meetingURL != nil,
                                             joinDefault: .joinAndRecord, isRecordingBusy: true)
            },
            captureMode: { card in
                switch card.kind {
                case .live: return TodayCardCaptureMode(mode: .inPerson)
                case .upcoming: return TodayCardCaptureMode(mode: .call)
                case .recorded: return nil
                }
            },
            onSetCaptureMode: { _, _ in },
            onSelect: { _ in },
            onActivate: { _ in },
            onRunRowAction: { _, _ in },
            onToggleFinished: {}
        )
        guard let forced else { return AnyView(band) }
        return AnyView(band.environment(\.transcriberForcedInteractionState, forced))
    }

    /// A snapshot of the real stop warning alert built by the controller, captured through
    /// AppKit's own alert view so the render page shows the shipped copy and button order.
    private static func stopWarningPreview(meetingTitle: String = "Fixture standup") -> AnyView {
        alertPreview(TranscriberController.stopRecordingAlert(for: StopRecordingWarning(meetingTitle: meetingTitle)))
    }

    /// The card the app shows for this alert, or a snapshot of AppKit's own alert view when the
    /// alert carries no card.
    private static func alertPreview(_ alert: NSAlert) -> AnyView {
        if let content = (alert as? TranscriberConfirmationAlert)?.content {
            return AnyView(TranscriberConfirmationCard(content: content, width: rem(520), onChoose: { _ in }))
        }
        let window = alert.window
        window.appearance = NSAppearance(named: .darkAqua)
        alert.layout()
        window.layoutIfNeeded()
        guard let content = window.contentView else { return AnyView(EmptyView()) }
        content.appearance = NSAppearance(named: .darkAqua)
        content.layoutSubtreeIfNeeded()
        guard let bitmap = content.bitmapImageRepForCachingDisplay(in: content.bounds) else {
            return AnyView(EmptyView())
        }
        content.cacheDisplay(in: content.bounds, to: bitmap)
        bitmap.size = content.bounds.size
        let image = NSImage(size: content.bounds.size)
        image.addRepresentation(bitmap)
        return AnyView(Image(nsImage: image).interpolation(.high))
    }

    /// The badge gallery, named so its grey copy in foundation-state-shots.swift draws the same
    /// rows without its colours.
    static var badgeGallery: ScreenshotReferenceRenderTests.Shot {
        gallery("badge", "Badges in every tone, with a symbol and monospaced") { _ in
            AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                row("neutral") { TranscriberBadge(text: "Imported") }
                row("accent") { TranscriberBadge(text: "Default", tone: .accent) }
                row("success") { TranscriberBadge(text: "Downloaded", tone: .success) }
                row("warning") { TranscriberBadge(text: "Needs review", tone: .warning) }
                row("destructive") { TranscriberBadge(text: "Failed", tone: .destructive) }
                row("symbol") { TranscriberBadge(text: "iPhone", tone: .neutral, symbol: "iphone") }
                row("monospaced") { TranscriberBadge(text: "MBP-14", monospaced: true) }
            })
        }
    }

    /// The notice gallery, named so its grey copy in foundation-state-shots.swift draws the same
    /// rows without its colours.
    static var noticeGallery: ScreenshotReferenceRenderTests.Shot {
        gallery("notice", "Notice panel, progress banner, blocker, banner, bar and outcome styles with honest processing status rows", width: 900) { _ in
            AnyView(VStack(alignment: .leading, spacing: rem(12)) {
                TranscriberNotice(style: .info, message: "Update available: an improved version of this model.")
                TranscriberNotice(style: .success, message: "The dictionary was saved.")
                TranscriberNotice(style: .failure, message: "People could not be loaded.")
                TranscriberNotice(style: .failure, title: "The summary failed", message: "Try again or choose another model.",
                                  actionTitle: "Try again", action: {},
                                  secondaryActionTitle: "Choose model", secondaryAction: {})
                TranscriberNotice(style: .failure, title: MeetingStartCopy.failureTitle, message: "The microphone did not start in time.",
                                  actionTitle: MeetingStartCopy.retryTitle, action: {},
                                  secondaryActionTitle: MeetingStartCopy.microphoneOnlyTitle, secondaryAction: {}, onDismiss: {})
                TranscriberNotice(style: .progress, title: MeetingStartCopy.startingTitle, message: "Loading the transcription model", actionTitle: "Cancel", action: {}, dismissHelp: "Cancel meeting preparation")
                TranscriberNotice(
                    style: .progress,
                    presentation: .progressBanner,
                    title: ProgressStatusRow.processingTitle,
                    message: ProgressStatusRow.processingDetail,
                    detail: ProgressStatusRow.processingDetail,
                    statusRows: [
                        ProgressStatusRow.recordingSaved(audioSeconds: 1_920),
                        ProgressStatusRow.transcription(processedSeconds: 252, totalSeconds: 1_920),
                        ProgressStatusRow.summary(transcriptExists: false, state: .queued),
                    ],
                    actionTitle: ProgressStatusRow.backToMeetingsTitle,
                    action: {}
                )
                TranscriberNotice(
                    style: .progress,
                    presentation: .progressBanner,
                    title: ProgressStatusRow.processingTitle,
                    message: ProgressStatusRow.processingDetail,
                    detail: ProgressStatusRow.processingDetail,
                    statusRows: [
                        ProgressStatusRow.recordingSaved(audioSeconds: 1_920),
                        ProgressStatusRow.transcription(processedSeconds: 1_920, totalSeconds: 1_920, isDone: true),
                        ProgressStatusRow.summary(transcriptExists: true, state: .summarizing),
                    ],
                    actionTitle: ProgressStatusRow.backToMeetingsTitle,
                    action: {}
                )
                TranscriberNotice(style: .info, presentation: .blocker, title: "Feature is off", message: "Turn it on in Settings under Experimental.", actionTitle: "Open settings", action: {})
                TranscriberNotice(style: .warning, presentation: .blocker, title: "Microphone is busy", message: "Finish the other recording first.", actionTitle: "Try again", action: {})
                TranscriberNotice(style: .info, presentation: .bar, message: "Format words per app", actionTitle: "Set up", action: {}, dismissHelp: "Skip app formatting", onDismiss: {})
                TranscriberNotice(style: .info, presentation: .toast, message: "Moved to Client projects", actionTitle: "Undo", action: {})
                TranscriberNotice(style: .info, presentation: .outcome, title: "Moved to Product", message: "Launch workshop is now in Product.", actionTitle: "Undo", action: {}, onDismiss: {})
                TranscriberNotice(style: .failure, presentation: .outcome, title: "Couldn't move Launch workshop", message: "The meeting is still in Workshops.", actionTitle: "Try again", action: {}, onDismiss: {})
                TranscriberNotice(style: .warning, presentation: .compact,
                                  message: MeetingMicHealthState.micAllZeroWhileSystemActive.userMessage!)
                    .frame(width: rem(180))
            })
        }
    }

    static func shots() -> [ScreenshotReferenceRenderTests.Shot] {
        let kinds: [(TranscriberButtonStyle.Kind, String)] = [
            (.primary, "primary"), (.secondary, "secondary"), (.raised, "raised"), (.tinted, "tinted"),
            (.recording, "recording"), (.destructive, "destructive"),
            (.destructiveTinted, "destructiveTinted"), (.quiet, "quiet"),
        ]
        return [
            gallery("buttons", "Every button kind at rest and disabled, the size ladder, and the rest, hover, pressed, focused, disabled and selected states on primary and secondary buttons") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    ForEach(kinds, id: \.1) { kind in
                        row(kind.1) {
                            HStack(spacing: rem(12)) {
                                Button {} label: { TranscriberButtonLabel("Save changes") }
                                    .buttonStyle(.transcriber(kind.0, size: kind.1 == "quiet" ? .regular : nil))
                                Button {} label: { TranscriberButtonLabel("Disabled") }
                                    .buttonStyle(.transcriber(kind.0, size: kind.1 == "quiet" ? .regular : nil))
                                    .disabled(true)
                                Button {} label: { Image(systemName: "plus").frame(width: rem(28), height: rem(28)) }
                                    .buttonStyle(.transcriber(kind.0, size: kind.1 == "quiet" ? .regular : nil, shape: .circle))
                            }
                        }
                    }
                    row("sizes") {
                        HStack(spacing: rem(8)) {
                            Button {} label: { TranscriberButtonLabel("Compact", size: .compact) }.buttonStyle(.transcriber(.primary, size: .compact))
                            Button {} label: { TranscriberButtonLabel("Regular", size: .regular) }.buttonStyle(.transcriber(.primary, size: .regular))
                            Button {} label: { TranscriberButtonLabel("Large", size: .large) }.buttonStyle(.transcriber(.primary, size: .large))
                        }
                    }
                    row("states, primary") { forcedRow("primary") {
                        Button {} label: { TranscriberButtonLabel("Primary") }.buttonStyle(.transcriber(.primary))
                    } }
                    row("states, secondary") { forcedRow("secondary") {
                        Button {} label: { TranscriberButtonLabel("Secondary") }.buttonStyle(.transcriber(.secondary))
                    } }
                })
            },
            gallery("button-shapes", "Button shapes: rounded, capsule, circle") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("rounded") { Button {} label: { Text("Rounded").padding(.horizontal, rem(12)).frame(minHeight: rem(28)) }.buttonStyle(.transcriber(.secondary)) }
                    row("capsule") { Button {} label: { Text("Capsule").padding(.horizontal, rem(12)).frame(minHeight: rem(28)) }.buttonStyle(.transcriber(.secondary, shape: .capsule)) }
                    row("circle") { Button {} label: { Image(systemName: "mic.fill").frame(width: rem(32), height: rem(32)) }.buttonStyle(.transcriber(.primary, shape: .circle)) }
                    row("row, flat") { Button {} label: { Text("Full-width row").frame(maxWidth: .infinity, alignment: .leading).padding(rem(8)) }.buttonStyle(.transcriber(.quiet, compresses: false)) }
                })
            },
            capsuleDetail,
            gallery("text-button", "Text-only action: caption, body and disabled, plus rest, hover, pressed, focused, disabled and selected states") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("caption") { TranscriberTextButton("Check again") {} }
                    row("body") { TranscriberTextButton("Manage key", font: TranscriberTheme.body(), color: TranscriberTheme.accentText) {} }
                    row("disabled") { TranscriberTextButton("Sign out") {}.disabled(true) }
                    row("states") { forcedRow("text") { TranscriberTextButton("Check again") {} } }
                })
            },
            gallery("field", "Text field: placeholder, value, focused, invalid, with a symbol, trailing aligned and the 36 point onboarding setup field") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("placeholder") { TextField("", text: .constant("")).textFieldStyle(.plain).transcriberField("Search meetings", value: "", isFocused: false) }
                    row("value") { TextField("", text: .constant("Quillet")).textFieldStyle(.plain).transcriberField("Word", value: "Quillet", isFocused: false) }
                    row("focused") { TextField("", text: .constant("Quillet")).textFieldStyle(.plain).transcriberField("Word", value: "Quillet", isFocused: true) }
                    row("invalid") { TextField("", text: .constant("0.3x")).textFieldStyle(.plain).transcriberField("Threshold", value: "0.3x", isFocused: false, isInvalid: true) }
                    row("leading symbol") { TextField("", text: .constant("")).textFieldStyle(.plain).transcriberField("Search", value: "", isFocused: false, leadingSymbol: "magnifyingglass") }
                    row("trailing aligned") { TextField("", text: .constant("250")).textFieldStyle(.plain).transcriberField(nil, value: "250", isFocused: false, trailingAligned: true, accessibilityLabel: "Delay").frame(width: rem(80)) }
                    row("setup field") { TextField("", text: .constant("Avery")).textFieldStyle(.plain).transcriberField("Enter your name", value: "Avery", isFocused: false, leadingSymbol: "person", font: TranscriberTheme.bodyMedium(), accessibilityLabel: "Your name", leadingSymbolSize: TranscriberFieldStyle.SetupMetrics.leadingSymbolSize, leadingSymbolInk: TranscriberTheme.textSecondary, contentSpacing: TranscriberFieldStyle.SetupMetrics.contentSpacing, minHeight: TranscriberFieldStyle.SetupMetrics.fieldHeight, horizontalPadding: TranscriberFieldStyle.SetupMetrics.horizontalPadding).frame(width: rem(340)) }
                })
            },
            gallery("switch", "Switches: on, off, disabled on and off, small, compact on and off, and rest, hover, pressed, focused, disabled and selected states") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("on") { Toggle("", isOn: .constant(true)).labelsHidden().toggleStyle(.transcriberSwitch) }
                    row("off") { Toggle("", isOn: .constant(false)).labelsHidden().toggleStyle(.transcriberSwitch) }
                    row("disabled on") { Toggle("", isOn: .constant(true)).labelsHidden().toggleStyle(.transcriberSwitch).disabled(true) }
                    row("disabled off") { Toggle("", isOn: .constant(false)).labelsHidden().toggleStyle(.transcriberSwitch).disabled(true) }
                    row("small") { Toggle("", isOn: .constant(true)).labelsHidden().toggleStyle(.transcriberSwitch).controlSize(.small) }
                    row("compact on") { Toggle("Compact", isOn: .constant(true)).labelsHidden().toggleStyle(.transcriberCompactSwitch) }
                    row("compact off") { Toggle("Compact", isOn: .constant(false)).labelsHidden().toggleStyle(.transcriberCompactSwitch) }
                    row("states") { forcedRow("switch") { ForcedSwitchCell() } }
                })
            },
            gallery("segmented-switch", "Segmented control: regular, compact, with symbols, tinted, disabled, keyed and full width") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("regular") { TranscriberSegmentedControl(options: ["Notes", "Transcript"], selection: .constant("Notes"), accessibilityLabel: "View", title: { $0 }) }
                    row("compact") { TranscriberSegmentedControl(options: ["Day", "Week", "Month"], selection: .constant("Week"), accessibilityLabel: "Range", size: .compact, title: { $0 }) }
                    row("symbols") { TranscriberSegmentedControl(options: ["chat", "terminal"], selection: .constant("chat"), accessibilityLabel: "Face", title: { $0.capitalized }, symbol: { $0 == "chat" ? "bubble.left" : "terminal" }) }
                    row("tinted selection") { TranscriberSegmentedControl(options: ["Notes", "Live"], selection: .constant("Live"), accessibilityLabel: "Pane", selectedKind: .tinted, title: { $0 }) }
                    row("provider default unset") { TranscriberSegmentedControl(options: ["Provider default", "Custom"], selection: .constant("Provider default"), accessibilityLabel: "Creativity", title: { $0 }, unset: { $0 == "Provider default" }) }
                    row("disabled") { TranscriberSegmentedControl(options: ["Notes", "Transcript"], selection: .constant("Notes"), accessibilityLabel: "View", title: { $0 }).disabled(true) }
                    row("keyed") { TranscriberSegmentedControl(options: ["Notes", "Transcript"], selection: .constant("Notes"), accessibilityLabel: "Document", style: .keyed, title: { $0 },
                                                               shortcut: { $0 == "Notes" ? TranscriberShortcut(key: .character("1"), .command) : TranscriberShortcut("2", .command) }) }
                    row("full width") { TranscriberSegmentedControl(options: ["Left", "Centre", "Right"], selection: .constant("Left"), accessibilityLabel: "Widget alignment", size: .compact, fillsWidth: true, title: { $0 }).frame(width: rem(320)) }
                })
            },
            badgeGallery,
            gallery("update-badge", "Update badge capsule: available and ready, static and routed to About", width: 360) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("available") { TranscriberUpdateBadge(state: .available) }
                    row("ready") { TranscriberUpdateBadge(state: .ready) }
                    row("routed") { TranscriberUpdateBadge(state: .available, action: {}) }
                    row("routed ready") { TranscriberUpdateBadge(state: .ready, action: {}) }
                })
            },
            gallery("phosphor-icons", "Phosphor glyphs at the four glyph sizes and three weights, with composed badges") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("sizes") {
                        HStack(spacing: rem(16)) {
                            TranscriberIcon(.magnifyingGlass, size: TranscriberTheme.glyphSmall)
                            TranscriberIcon(.folderSimple, size: TranscriberTheme.glyphMedium)
                            TranscriberIcon(.microphone, size: TranscriberTheme.glyphLarge)
                            TranscriberIcon(.waveform, size: TranscriberTheme.glyphDisplay, weight: .display)
                        }
                        .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                    row("weights") {
                        HStack(spacing: rem(16)) {
                            TranscriberIcon(.check, size: TranscriberTheme.glyphLarge)
                            TranscriberIcon(.checkCircle, size: TranscriberTheme.glyphLarge, weight: .state)
                            TranscriberIcon(.magnifyingGlass, size: TranscriberTheme.glyphDisplay, weight: .display)
                        }
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    }
                    row("badges") {
                        HStack(spacing: rem(16)) {
                            TranscriberIcon(.microphone, size: TranscriberTheme.glyphLarge, badge: .plus)
                            TranscriberIcon(.waveform, size: TranscriberTheme.glyphLarge, badge: .warning)
                            TranscriberIcon(.folderSimple, size: TranscriberTheme.glyphLarge, badge: .gear)
                            TranscriberIcon(.clock, size: TranscriberTheme.glyphLarge, badge: .questionMark)
                            TranscriberIcon(.scan, size: TranscriberTheme.glyphLarge, badge: .text)
                        }
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    }
                })
            },
            gallery("chip", "Filter chips on and off at the 28 point header size with the outline at half the height, and a dense row of chips at the 22 point step") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("on") { Button {} label: { Text("Clients").padding(.horizontal, rem(10)).frame(minHeight: rem(28)) }.buttonStyle(.transcriber(.tinted, shape: .capsule)).overlay { TranscriberControlShape.capsule.strokeBorder(TranscriberTheme.textSecondary, lineWidth: 1).allowsHitTesting(false) } }
                    row("off") { Button {} label: { Text("Team").padding(.horizontal, rem(10)).frame(minHeight: rem(28)) }.buttonStyle(.transcriber(.quiet, shape: .capsule)) }
                    row("row of chips") {
                        HStack(spacing: rem(6)) {
                            ForEach(["All", "Clients", "Product", "Team"], id: \.self) { tag in
                                Button {} label: { Text(tag).padding(.horizontal, rem(10)).frame(minHeight: rem(22)) }
                                    .buttonStyle(.transcriber(tag == "Clients" ? .tinted : .quiet, shape: .capsule))
                            }
                        }
                    }
                })
            },
            gallery("new-feature-badges", "New-feature and sync-origin badges") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("new feature") { NewFeatureBadge(feature: .liveDictation) }
                    row("sync origin") { SyncOriginBadge(label: "iPhone") }
                })
            },
            gallery("card", "Card chrome: raised and inset, a tight inset and a people card") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("raised") {
                        TranscriberCard(style: .raised) {
                            VStack(alignment: .leading, spacing: rem(4)) {
                                Text("Weekly recap").font(TranscriberTheme.headline()).foregroundStyle(TranscriberTheme.textPrimary)
                                Text("Four meetings and twelve dictations this week.").font(TranscriberTheme.callout()).foregroundStyle(TranscriberTheme.textSecondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    row("inset, tight") {
                        TranscriberCard(style: .inset, inset: TranscriberTheme.spacing8) {
                            Text("Storage used: 1.2 GB").font(TranscriberTheme.callout()).foregroundStyle(TranscriberTheme.textPrimary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    row("people card") {
                        PeopleCard {
                            HStack(spacing: rem(10)) {
                                PeopleMonogram(name: SampleLibrary.people[0])
                                Text(SampleLibrary.people[0]).font(TranscriberTheme.body()).foregroundStyle(TranscriberTheme.textPrimary)
                            }
                        }
                    }
                })
            },
            gallery("empty-state", "Empty state with the shared creation actions, with one primary action and without one", width: 560) { _ in
                AnyView(VStack(spacing: rem(24)) {
                    TranscriberEmptyState(symbol: "person.wave.2", title: "No meetings yet", detail: "Record a meeting or use an audio file.") {
                        TranscriberCreationActions(onNewMeeting: {}, onImportAudio: {})
                    }
                    TranscriberEmptyState(symbol: "person.wave.2", title: "No meetings yet", detail: "Record a meeting or use an audio file.") {
                        Button {} label: { TranscriberButtonLabel("Start meeting") }.buttonStyle(.transcriber(.primary))
                    }
                    TranscriberEmptyState(symbol: "book.closed", title: "No words in the dictionary", detail: "Add names and terms the transcriber should spell your way.") { EmptyView() }
                })
            },
            gallery("creation-actions", "Creation actions: Start meeting carrying its Command-N key cap beside Import audio, both secondary, and the pair with Start meeting disabled", width: 560) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(16)) {
                    row("rest") {
                        TranscriberCreationActions(onNewMeeting: {}, onImportAudio: {})
                    }
                    row("start meeting disabled") {
                        TranscriberCreationActions(isNewMeetingDisabled: true, onNewMeeting: {}, onImportAudio: {})
                    }
                })
            },
            gallery("page-header", "Page title and page header with a subtitle and actions", width: 760) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(20)) {
                    PageTitle("Dictations")
                    PageHeader("People", subtitle: "Voices that Skilled Transcriber recognizes in your meetings") {
                        Button {} label: { Text("Add person").padding(.horizontal, rem(12)).frame(minHeight: rem(28)) }.buttonStyle(.transcriber(.secondary))
                    }
                })
            },
            gallery("settings-rows", "Settings heading, rows with a switch and a menu, the real control a definition draws in a form card row, and notes in three tones", width: 760) { fixture in
                AnyView(VStack(alignment: .leading, spacing: rem(12)) {
                    SettingsSectionHeading(title: "Recording")
                    SettingsRow(label: "Save recordings", description: "Keep the audio of each meeting next to its notes.") {
                        Toggle("", isOn: .constant(true)).labelsHidden().toggleStyle(.transcriberSwitch)
                    }
                    SettingsRow(label: "Summary language", description: nil) {
                        TranscriberPopUpButton(itemID: "settings-rows-summary-language", label: "Summary language",
                                               choices: [TranscriberAction(id: "en", title: "English", symbol: "")],
                                               selectedIndex: 0, isFormField: true, onSelect: { _ in })
                    }
                    SettingsRow(label: "Live dictation", description: "Type as you speak.", newFeature: .liveDictation) {
                        Toggle("", isOn: .constant(false)).labelsHidden().toggleStyle(.transcriberSwitch)
                    }
                    // The real control a setting definition draws, in the form card row the
                    // Settings page uses, with the page's own label for the setting.
                    SettingsRow(label: "Sound effects", controlWidth: nil) {
                        TranscriberSettingControl(controller: fixture.controller, id: "sound")
                    }
                    .environment(\.settingsGroupStyle, .formCard)
                    SettingsNote("Recordings stay on this Mac.")
                    SettingsNote("The microphone is in use by another app.", tone: .warning)
                    SettingsNote("The model could not be loaded.", tone: .error)
                }
                .environment(\.transcriberSettingDefinitions, fixture.controller.settingsDefinitions()))
            },
            gallery("meeting-row", "Meeting rows, unselected, selected and with a saved recording, plus rest, hover, pressed, focused, disabled and selected states", width: 900) { fixture in
                let saved = fixture.meeting(fixture.playerMeetingID)
                let rows = Array(fixture.appState.meetingRows.prefix(2)) + (saved.map { [$0] } ?? [])
                return AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { index, record in
                        row(["unselected", "selected", "saved recording"][min(index, 2)]) {
                            TranscriberListRow(
                                icon: MeetingsListLogic.icon(for: record, recordingIsLive: true),
                                title: record.title,
                                accessories: MeetingsListLogic.accessories(for: record, folderName: index == 1 ? SampleLibrary.clientFolderName : nil),
                                isSelected: index == 1,
                                onSelect: {},
                                onActivate: {}
                            )
                        }
                    }
                    if let first = rows.first {
                        forcedList {
                            TranscriberListRow(icon: MeetingsListLogic.icon(for: first, recordingIsLive: true), title: first.title,
                                          accessories: MeetingsListLogic.accessories(for: first, folderName: nil), isSelected: false,
                                          onSelect: {}, onActivate: {})
                        }
                    }
                })
            },
            gallery("action-bar", "The action bar as a page header, with its rule and as a raised footer, with and without a toast, with a notice, the filled page action, the page glyph before each title with a detail glyph that yields to it, an open edit drawing Cancel and Save, a secondary action with no key, the filled primary, the selected item context, the edit session with Editing, Unsaved, an error jump and the page-wide draft status beside Cancel and Save, the key caps, the 71 point setup footer, a tight header that gives up Ask and then the second action, a tight edit that puts its label on a line of its own, and rest, hover, pressed, focused, disabled and selected states", width: 900) { fixture in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("setup") {
                        TranscriberActionBar(title: "Access", style: .setup, setupLeadingLabel: "Back", onSetupLeading: {}, setupQuietLabel: "Set up later", onSetupQuiet: {}, setupPrimaryLabel: "Continue", onSetupPrimary: {}).frame(width: rem(604))
                    }
                    row("setup disabled") {
                        TranscriberActionBar(title: "Welcome", style: .setup, setupPrimaryLabel: "Continue", setupPrimaryEnabled: false, onSetupPrimary: {}).frame(width: rem(604))
                    }
                    row("count") {
                        TranscriberActionBar(title: "Meetings", detail: "8 meetings", titleSymbol: DashboardTab.meetings.barSymbol,
                                        primaryLabel: "Open meeting", onAsk: {}, onActions: {}).frame(width: rem(700))
                    }
                    row("page action") {
                        TranscriberActionBar(title: "Widgets", detail: "Widgets", titleSymbol: DashboardTab.widgets.barSymbol,
                                        pageActionLabel: "Edit widgets", pageActionSymbol: .pencilSimple, onPageAction: {}, onAsk: {}, onActions: {}).frame(width: rem(700))
                    }
                    row("detail glyph") {
                        TranscriberActionBar(title: "Insights", detail: "All stats stay on this Mac.",
                                        detailSymbol: .lockSimple, titleSymbol: DashboardTab.insights.barSymbol,
                                        secondaryLabel: "Copy summary", secondaryShortcut: TranscriberShortcut("c", .command), onSecondary: {},
                                        onAsk: {}, onActions: {}).frame(width: rem(700))
                    }
                    row("page section") {
                        TranscriberActionBar(title: "Shortcuts", detail: "42 shortcuts", titleSymbol: DashboardTab.shortcuts.barSymbol,
                                        primaryLabel: "Record shortcut", onAsk: {}, onActions: {}).frame(width: rem(700))
                    }
                    row("editing") {
                        TranscriberActionBar(title: "Dictionary", titleSymbol: DashboardTab.dictionary.barSymbol,
                                        onAsk: {}, onActions: {},
                                        editSession: .draft(context: "fenkaru · Write as", isDirty: true)).frame(width: rem(700))
                    }
                    row("no key") {
                        TranscriberActionBar(title: "People", context: "3 people", titleSymbol: DashboardTab.people.barSymbol,
                                        secondaryLabel: "Edit email", onSecondary: {},
                                        primaryLabel: "Rename", onAsk: {}, onActions: {}).frame(width: rem(700))
                    }
                    row("filled") {
                        TranscriberActionBar(title: "Templates", titleSymbol: DashboardTab.templates.barSymbol,
                                        primaryLabel: "New template", primaryShortcut: nil,
                                        primaryProminence: .filled, onAsk: {}, onActions: {},
                                        placement: .headerWithRule).frame(width: rem(700))
                    }
                    row("context") {
                        TranscriberActionBar(title: "Templates", context: "One to one", titleSymbol: DashboardTab.templates.barSymbol,
                                        secondaryLabel: "New template",
                                        secondaryShortcut: TemplatesShortcuts.newTemplate, onSecondary: {},
                                        primaryLabel: "Duplicate to edit", onAsk: {}, onActions: {}).frame(width: rem(700))
                    }
                    row("edit clean") {
                        TranscriberActionBar(title: "People", titleSymbol: DashboardTab.people.barSymbol, onAsk: {}, onActions: {},
                                        editSession: .draft(context: "Avery Quinn · Email", isDirty: false)).frame(width: rem(700))
                    }
                    row("edit nothing yet") {
                        TranscriberActionBar(title: "Templates", titleSymbol: DashboardTab.templates.barSymbol, onAsk: {}, onActions: {}, placement: .headerWithRule,
                                        editSession: .draft(isDirty: false, hasSomethingToCancel: false)).frame(width: rem(700))
                    }
                    row("edit unsaved") {
                        TranscriberActionBar(title: "People", titleSymbol: DashboardTab.people.barSymbol, onAsk: {}, onActions: {},
                                        editSession: .draft(context: "Avery Quinn · Email", isDirty: true)).frame(width: rem(700))
                    }
                    row("edit error") {
                        TranscriberActionBar(title: "People", titleSymbol: DashboardTab.people.barSymbol, onAsk: {}, onActions: {},
                                        editSession: .draft(context: "Avery · Email", isDirty: true, errorCount: 1)).frame(width: rem(700))
                    }
                    row("edit page") {
                        TranscriberActionBar(title: "Templates", titleSymbol: DashboardTab.templates.barSymbol, onAsk: {}, onActions: {}, placement: .headerWithRule,
                                        editSession: .draft(isDirty: true)).frame(width: rem(700))
                    }
                    row("toast") {
                        TranscriberActionBar(title: "Meetings", titleSymbol: DashboardTab.meetings.barSymbol,
                                        toast: "Moved to \(SampleLibrary.clientFolderName)", primaryLabel: "Join & transcribe", onAsk: {}, onActions: {}).frame(width: rem(700))
                    }
                    row("notice") {
                        TranscriberActionBar(title: "Dictations", titleSymbol: DashboardTab.dictations.barSymbol,
                                        notice: AnyView(ActivityNotice.formatting.noticeView(appState: fixture.appState,
                                                                                             controller: fixture.controller)),
                                        primaryLabel: "Copy", onAsk: {}, onActions: {}).frame(width: rem(700))
                    }
                    row("key caps") {
                        HStack(spacing: rem(12)) {
                            ForEach(MeetingsBottomEdge.listShortcuts + [MeetingsBottomEdge.stopShortcut, .returnKey, ActivityShortcuts.paste, ActivityShortcuts.details], id: \.self) {
                                TranscriberShortcutHint(shortcut: $0)
                            }
                        }
                    }
                    row("header with rule") {
                        TranscriberActionBar(title: "Templates", detail: "2 custom, 6 starters", titleSymbol: DashboardTab.templates.barSymbol,
                                        primaryLabel: "Edit template",
                                        onAsk: {}, onActions: {}, placement: .headerWithRule).frame(width: rem(700))
                    }
                    row("footer") {
                        TranscriberActionBar(title: "Search", detail: "12 results", titleSymbol: .magnifyingGlass,
                                        primaryLabel: "Open", onActions: {}, placement: .footer).frame(width: rem(700))
                    }
                    row("tight header") {
                        VStack(alignment: .leading, spacing: rem(4)) {
                            ForEach([520, 451], id: \.self) { width in
                                TranscriberActionBar(title: "People", context: "2 people · 1 unnamed", titleSymbol: DashboardTab.people.barSymbol,
                                                secondaryLabel: "Edit email",
                                                onSecondary: {}, primaryLabel: "Rename", onAsk: {}, onActions: {}).frame(width: rem(CGFloat(width)))
                            }
                        }
                    }
                    row("tight edit") {
                        TranscriberActionBar(title: "People", titleSymbol: DashboardTab.people.barSymbol, onAsk: {}, onActions: {}, placement: .headerWithRule,
                                        editSession: .draft(context: "Avery Quinn · Email", isDirty: true, errorCount: 1)).frame(width: rem(451))
                    }
                    row("states") {
                        VStack(alignment: .leading, spacing: rem(4)) {
                            ForEach(forcedStates, id: \.self) { state in
                                HStack(spacing: rem(10)) {
                                    Text(stateName(state))
                                        .font(.system(size: rem(10), design: .monospaced))
                                        .foregroundStyle(TranscriberTheme.textTertiary)
                                        .frame(width: rem(60), alignment: .leading)
                                    TranscriberActionBar(title: "Meetings", detail: "8 meetings", titleSymbol: DashboardTab.meetings.barSymbol,
                                        primaryLabel: "Open meeting", onAsk: {}, onActions: {})
                                        .environment(\.transcriberForcedInteractionState, state)
                                        .frame(width: rem(600))
                                }
                            }
                        }
                    }
                })
            },
            gallery("action-panel", "The action panel: sections, icons, shortcuts and a destructive action, the move action carrying its folder page like the meetings list gives it, and a list longer than its panel, ending on a whole row above the More below line", width: 520) { fixture in
                AnyView(VStack(alignment: .leading, spacing: TranscriberTheme.spacing20) {
                    TranscriberActionPanel(
                    sections: [
                        TranscriberActionSection(id: "meeting", title: "Meeting", actions: [
                            TranscriberAction(id: "open", title: "Open meeting", symbol: "arrow.up.right.square", shortcut: .returnKey),
                            TranscriberAction(id: "rename", title: "Rename…", symbol: "pencil", shortcut: MeetingsBottomEdge.renameShortcut),
                            TranscriberAction(id: "move", title: "Move to folder", symbol: "folder", shortcut: MeetingsBottomEdge.moveShortcut,
                                children: TranscriberFolderSections.sections(idPrefix: "gallery-move", folders: fixture.appState.folders, selected: nil,
                                    onPick: { _, _ in }, onNewFolder: { })),
                            TranscriberAction(id: "delete", title: "Delete meeting…", symbol: "trash", shortcut: MeetingsBottomEdge.deleteShortcut, role: .destructive),
                        ]),
                        TranscriberActionSection(id: "screen", title: "Meetings", actions: [
                            TranscriberAction(id: "new", title: "Start meeting", symbol: "person.wave.2", shortcut: MeetingsBottomEdge.newMeetingShortcut),
                            TranscriberAction(id: "import", title: "Import audio file…", symbol: "square.and.arrow.down", isEnabled: false),
                        ]),
                    ],
                    selectedID: "open",
                    query: .constant(""),
                    onRun: { _ in }
                    )
                    TranscriberActionPanel(
                        sections: [TranscriberActionSection(id: "sections", title: "Sections", actions: SettingsTab.allCases.map { tab in
                            TranscriberAction(id: tab.id, title: tab.title, symbol: tab.symbol, mark: tab == .general ? .on : .none)
                        })],
                        selectedID: "general", query: .constant(""), maximumHeight: 260, onRun: { _ in }
                    )
                })
            },
            gallery("dictation-row", "Dictation rows of one line, unselected, selected and with an app", width: 760) { fixture in
                let entries = Array(fixture.appState.dictationRows.prefix(3)).map(TimelineEntry.dictation)
                return AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    ForEach(Array(entries.enumerated()), id: \.offset) { index, entry in
                        row(["unselected", "selected", "third"][min(index, 2)]) {
                            ActivityRowView(
                                row: ActivityListLogic.row(for: entry, showsKind: false),
                                entry: entry,
                                isSelected: index == 1,
                                isExpanded: false,
                                controller: fixture.controller,
                                onSelect: {},
                                onActivate: {},
                                showsCaret: true,
                                onToggleDetails: {}
                            )
                        }
                    }
                })
            },
            gallery("sidebar", "Sidebar with Meetings selected and its folder open", width: 300) { fixture in
                fixture.show(.meetings)
                return AnyView(SidebarView(appState: fixture.appState, controller: fixture.controller).frame(height: rem(720)))
            },
            gallery("player", "Recording player with a synthetic recording", width: 760) { fixture in
                AnyView(MeetingRecordingPlayerView(recordingPath: fixture.recordingPath))
            },
            gallery("transcript-bubbles", "Finished transcript turns in the speaker gutter: time link, fixed speaker column, message text, the active playing row, a cited row, a shared search highlight match and a line with no time", width: 760) { _ in
                AnyView(VStack(alignment: .leading, spacing: 0) {
                    TranscriberTranscriptTurn(time: "07:38", speaker: "Avery Quinn",
                                         text: "What happens if someone needs to get a file out halfway through the migration?")
                    TranscriberTranscriptTurn(time: "08:24", speaker: "Jordan Vale",
                                         text: "Let's keep the old exporter available until the migration is done.",
                                         highlightTerms: ["exporter"], isActive: true)
                    TranscriberTranscriptTurn(time: "08:41", speaker: "Avery Quinn",
                                         text: "Okay. I'll put both paths in the release note.", isCited: true)
                    TranscriberTranscriptTurn(time: nil, speaker: "Unknown speaker",
                                         text: "A line with no time keeps plain time.")
                })
            },
            gallery("live-transcript-bubbles", "Live transcript lines: final and in progress, the in-progress row carrying its running time beside the wave", width: 560) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(8)) {
                    LiveTranscriptBubble(speaker: "You", timestamp: "00:04", lines: ["Let us start with the launch checklist."], isUser: true, isPartial: false)
                    LiveTranscriptBubble(speaker: "Others", timestamp: "00:11", lines: ["The store page copy is final."], isUser: false, isPartial: false)
                    LiveTranscriptBubble(speaker: "Others", timestamp: "00:23", lines: ["And the release note goes out"], isUser: false, isPartial: true)
                })
            },
            gallery("recording-controls", "Pause and resume, stop", width: 560) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("recording") { RecordingPauseButton(isPaused: false) {} }
                    row("paused") { RecordingPauseButton(isPaused: true) {} }
                    row("stop") { Button {} label: { RecordingControlLabel(title: "Stop", systemImage: "stop.fill") }.buttonStyle(.transcriber(.recording)) }
                })
            },
            gallery("capture-mode-control", "Capture mode control: Live meeting and In person, mini on a Today card and compact in a header, disabled during a switch, and the floating live transcript header with it", width: 900) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("mini, live meeting") { MeetingCaptureModeSwitch(mode: .call, size: .mini) { _ in } }
                    row("mini, in person") { MeetingCaptureModeSwitch(mode: .inPerson, size: .mini) { _ in } }
                    row("compact, live meeting") { MeetingCaptureModeSwitch(mode: .call) { _ in } }
                    row("compact, in person") { MeetingCaptureModeSwitch(mode: .inPerson) { _ in } }
                    row("switching") { MeetingCaptureModeSwitch(mode: .inPerson) { _ in }.disabled(true) }
                    row("floating, live") { Fixture.floatingPanel(mode: .call) }
                    row("floating, refused") { Fixture.floatingPanel(mode: .inPerson, notice: "Couldn't switch to Live meeting") }
                })
            },
            gallery("preparation-banner", "Meeting preparation notice", width: 760) { _ in
                AnyView(TranscriberNotice(style: .progress, presentation: .banner,
                                     title: MeetingStartCopy.startingTitle,
                                     message: "Loading the transcription model",
                                     actionTitle: "Cancel", action: {}, dismissHelp: "Cancel meeting preparation"))
            },
            gallery("people-parts", "Monograms, action label, the Voice cell playing, at rest and without a sample, the source badges and error lines", width: 900) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("monograms") {
                        HStack(spacing: rem(8)) {
                            ForEach(SampleLibrary.people, id: \.self) { PeopleMonogram(name: $0) }
                            PeopleMonogram(name: SampleLibrary.people[0], size: PeopleMonogram.headerSize)
                        }
                    }
                    row("action label") { Button {} label: { PeopleActionLabel("Name voice") }.buttonStyle(.transcriber(.secondary)) }
                    row("voice cell") {
                        HStack(spacing: rem(16)) {
                            PeopleVoiceCell(samples: 3, isPlaying: false, label: SampleLibrary.people[0]) {}
                            PeopleVoiceCell(samples: 1, isPlaying: true, label: SampleLibrary.people[1]) {}
                            PeopleVoiceCell(samples: 0, isPlaying: false, label: SampleLibrary.people[2]) {}
                        }
                    }
                    row("source badges") {
                        HStack { ForEach(MeetingPersonSource.allCases, id: \.self) { TranscriberBadge(text: PeopleTable.sourceLabel($0), neutralInk: TranscriberTheme.textSecondary) } }
                    }
                    row("error line") { PeopleErrorLine(message: "The voice could not be saved.") }
                    row("error notice") { TranscriberNotice(style: .failure, message: "People could not be loaded.") }
                })
            },
            gallery("dictionary-parts", "Dictionary selection toggle, tags cell with its overflow count and plus, and the filter empty state", width: 900) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("selection on") { DictionarySelectionToggle(isOn: true, label: "Select Quillet") {} }
                    row("selection off") { DictionarySelectionToggle(isOn: false, label: "Select Telodo") {} }
                    row("tags") { DictionaryTagsCell(tags: ["Product", "Clients", "Team", "Models"], showsAdd: true, onOpen: {}).frame(width: rem(260)) }
                    row("no tags") { DictionaryTagsCell(tags: [], showsAdd: true, onOpen: {}).frame(width: rem(260)) }
                    row("filter empty") {
                        // The page's own words for a filter that leaves no word, from its logic.
                        let copy = filterEmptyCopy
                        TranscriberEmptyState(symbol: "line.3.horizontal.decrease", title: copy.title, detail: copy.detail) {
                            Button {} label: { TranscriberButtonLabel(copy.action) }.buttonStyle(.transcriber(.secondary))
                        }
                    }
                })
            },
            gallery("inline-table-parts", "Editable table parts: the sortable header with its active column arrow, the three cell states, the sort chip, the value meter, the pinned and plain group lines, the disclosure triangle, a folded-out child row with its indent guide and the show-more child row", width: 900) { _ in
                let columns: [TranscriberTableColumn<DictionarySortKey>] = DictionaryTable.columns
                let layout = TranscriberInlineTableLayout.layout(columns, tableWidth: rem(600), scale: TranscriberTheme.zoom.factor)
                return AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("header, A to Z") {
                        TranscriberTableHeader(layout: layout, activeKey: .word, ascending: true) { _ in }.frame(width: rem(600))
                    }
                    row("header, High to low") {
                        TranscriberTableHeader(layout: layout, activeKey: .threshold, ascending: false) { _ in }.frame(width: rem(600))
                    }
                    row("cell at rest") { Text("Brennix Labs").font(TranscriberTheme.font(size: 13)).transcriberInlineCell(.rest).padding(.leading, rem(TranscriberInlineTableMetrics.horizontalInset)).frame(width: rem(180), alignment: .leading) }
                    row("cell, row hovered") { Text("Brennix Labs").font(TranscriberTheme.font(size: 13)).transcriberInlineCell(.hover).padding(.leading, rem(TranscriberInlineTableMetrics.horizontalInset)).frame(width: rem(180), alignment: .leading) }
                    row("cell, focused") { Text("Brennix Labs").font(TranscriberTheme.font(size: 13)).transcriberInlineCell(.focus).padding(.leading, rem(TranscriberInlineTableMetrics.horizontalInset)).frame(width: rem(180), alignment: .leading) }
                    row("sort chip") {
                        TranscriberTableSortChip(columns: columns, activeKey: .word, ascending: true) { _, _ in }
                    }
                    row("meter, threshold 85 percent: half of its range") { TranscriberInlineMeter(progress: DictionaryTable.meterProgress(0.85)) }
                    row("pinned group") { TranscriberTableGroupHeader(title: "Needs a name", count: 2, needsAction: true, note: "Name voices in meetings").frame(width: rem(420)) }
                    row("group") { TranscriberTableGroupHeader(title: "Voices", count: 6).frame(width: rem(420)) }
                    row("disclosure, folded and open") {
                        HStack { TranscriberTableDisclosure(isExpanded: false, label: "meetings") {}; TranscriberTableDisclosure(isExpanded: true, label: "meetings") {} }
                    }
                    row("child row") { TranscriberTableChildRow(title: SampleLibrary.meetingTitles[1], detail: "11 Dec", indent: 24, guideOffset: 8) {}.frame(width: rem(420)) }
                    row("show more") { TranscriberTableChildRow(title: "Show 20 more", indent: 24, guideOffset: 8, style: .showMore) {}.frame(width: rem(420)) }
                })
            },
            gallery("form-parts", "Guided form parts: the section header with its note, caption and help line, the info and suggestion callouts with actions, the two insert tag groups, the popover title, the Menu panel trigger and the text area at rest, focused and invalid", width: 900) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("section header") {
                        TranscriberFormSectionHeader("Instructions", caption: "What the model should write and how",
                                                help: "Sent with every summary. Write the sections you want.").frame(width: rem(460))
                    }
                    row("section header, note") {
                        TranscriberFormSectionHeader("Output layout", help: "The exact headings and order of the notes.", note: "Optional").frame(width: rem(460))
                    }
                    row("callout, info") {
                        TranscriberCallout(TranscriberCallout.lead("Starters are read-only.", "Duplicate one to change it.")).frame(width: rem(460))
                    }
                    row("callout, suggestion") {
                        TranscriberCallout(Text("Your instructions contain 3 headings."), tone: .suggestion) {
                            HStack(spacing: rem(8)) {
                                Button {} label: { TranscriberButtonLabel("Create layout", size: .regular) }
                                    .buttonStyle(.transcriber(.secondary, size: .regular))
                                Button {} label: { TranscriberButtonLabel("Keep instructions only", size: .regular) }
                                    .buttonStyle(.transcriber(.quiet, size: .regular))
                            }
                        }
                        .frame(width: rem(460))
                    }
                    row("tag group, app") {
                        TranscriberTagGroup(title: "Filled by the app", tags: MeetingTemplatePlaceholder.appFilled.map {
                            TranscriberTagGroup.Tag(id: $0.rawValue, label: $0.token)
                        }) { _ in }
                    }
                    row("tag group, model") {
                        TranscriberTagGroup(title: "Written by the model", tags: MeetingTemplatePlaceholder.modelFilled.map {
                            TranscriberTagGroup.Tag(id: $0.rawValue, label: $0.token, symbol: "sparkle")
                        }) { _ in }
                    }
                    row("popover title") { TranscriberPopoverTitle(title: "Icon", detail: "Checklist").frame(width: rem(260)) }
                    row("menu button") {
                        TranscriberMenuButton(itemID: "gallery-menu-button", title: "Start from a starter", sections: [])
                    }
                    row("text area") {
                        Text("## Summary\n{{summary}}").font(TranscriberTheme.font(size: 12, design: .monospaced))
                            .frame(width: rem(440), alignment: .leading).padding(rem(12)).transcriberTextArea(fill: TranscriberTheme.backgroundRaised)
                    }
                    row("text area, focused") {
                        Text("## Summary\n{{summary}}").font(TranscriberTheme.font(size: 12, design: .monospaced))
                            .frame(width: rem(440), alignment: .leading).padding(rem(12)).transcriberTextArea(isFocused: true, fill: TranscriberTheme.backgroundRaised)
                            // The ring draws for keyboard focus only, so the gallery forces the
                            // focused state on this cell alone, as the focus-ring gallery does.
                            .environment(\.transcriberForcedInteractionState, .focused)
                    }
                    row("text area, invalid") {
                        Text("## Owner\n{{owner}}").font(TranscriberTheme.font(size: 12, design: .monospaced))
                            .frame(width: rem(440), alignment: .leading).padding(rem(12)).transcriberTextArea(isInvalid: true, fill: TranscriberTheme.backgroundRaised)
                    }
                })
            },
            gallery("small-parts", "Sidebar toggle, waveform mark and app icon", width: 560) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("sidebar expanded") { SidebarToggleButton(isCollapsed: false) {} }
                    row("sidebar collapsed") { SidebarToggleButton(isCollapsed: true) {} }
                    row("sidebar overlay") { SidebarToggleButton(isCollapsed: false, closesOverlay: true) {} }
                    row("waveform mark") { MWaveformIcon().frame(width: rem(24), height: rem(16)).foregroundStyle(TranscriberTheme.textPrimary) }
                    row("app icon") { TargetApplicationIconView(appName: "Notes", bundleIdentifier: "com.example.notes") }
                })
            },
            gallery("folder-tile", "Folder tile specimens: the timeline tile at small, medium and large in rest, hover and selected states, an empty folder with its dashed plate and its 0 meetings line, and Unfiled with its dashed edge", width: 760) { _ in
                let end = Date(timeIntervalSince1970: 1_797_000_000)
                let window = DateInterval(start: end.addingTimeInterval(-56 * 86_400), end: end)
                func summary(_ name: String, id: Int64?, count: Int, empty: Bool = false) -> FolderSummary {
                    let offsets: [Double] = [2, 5, 7, 10, 14, 18, 21, 25, 29, 34, 39, 43, 47, 50, 54]
                    let minutes: [Double] = [20, 45, 30, 55, 25, 40, 20, 35, 50, 30, 45, 25, 55, 20, 40]
                    let spans = empty ? [] : offsets.enumerated().map { index, days in
                        FolderMeetingSpan(start: end.addingTimeInterval(-days * 86_400), duration: minutes[index % minutes.count] * 60)
                    }
                    let newest = empty ? nil : FolderLatestMeeting(id: 1, title: "Roadmap review", date: end.addingTimeInterval(-2 * 86_400), duration: 55 * 60)
                    return FolderSummary(id: id, name: name, directCount: count, count: count, subfolderCount: 0,
                                         newestDate: newest?.date, totalDuration: Double(count) * 1_800,
                                         people: empty ? [] : Array(SampleLibrary.people.prefix(2)), newestMeetings: newest.map { [$0] } ?? [],
                                         recentMeetings: spans, timelineWindow: window)
                }
                let launch = summary("Launch planning", id: 1, count: 38)
                let archive = summary("Archive", id: 2, count: 0, empty: true)
                let unfiled = summary("Unfiled", id: nil, count: 10)
                return AnyView(VStack(alignment: .leading, spacing: rem(12)) {
                    row("small, rest, hover, selected") {
                        HStack(spacing: rem(12)) {
                            FolderTile(summary: launch, width: 48, state: .rest)
                            FolderTile(summary: launch, width: 48, state: .hover)
                            FolderTile(summary: launch, width: 48, state: .selected)
                        }
                    }
                    row("medium, rest, hover, selected") {
                        HStack(spacing: rem(12)) {
                            FolderTile(summary: launch, width: 96, state: .rest)
                            FolderTile(summary: launch, width: 96, state: .hover)
                            FolderTile(summary: launch, width: 96, state: .selected)
                            FolderTile(summary: archive, width: 96, state: .rest)
                            FolderTile(summary: unfiled, width: 96, state: .rest)
                        }
                    }
                    row("large, rest, selected") {
                        HStack(spacing: rem(12)) {
                            FolderTile(summary: launch, width: 144, state: .rest)
                            FolderTile(summary: launch, width: 144, state: .selected)
                        }
                    }
                    row("label and info") {
                        VStack(spacing: rem(6)) {
                            FolderTileLabel(text: "Launch planning", state: .rest)
                            FolderTileLabel(text: "Launch planning", state: .selected)
                            FolderTileMeta(text: "38 meetings")
                            FolderTileMeta(text: FolderBrowserLogic.tileInfoLabel(archive))
                        }
                    }
                })
            },
            gallery("folder-browser-parts", "Folder browser parts: the sort chip for a descending date and an ascending name, the icon-size slider at its three steps and the one-row header path bar with back, forward, the meta figure and the icon-size slider", width: 900) { _ in
                let root = FolderBrowserCrumb(kind: .root, title: "Meetings", symbol: "person.wave.2", isLocation: true, hasMenu: true)
                let clients = FolderBrowserCrumb(kind: .folder(4), title: "Clients", symbol: "folder", isLocation: true, hasMenu: true)
                let halvik = FolderBrowserCrumb(kind: .folder(5), title: "Halvik", symbol: "folder", isLocation: false, hasMenu: false)
                return AnyView(VStack(alignment: .leading, spacing: rem(12)) {
                    row("sort chip, descending") { TranscriberSortChip(itemID: "gallery-sort-chip", title: "Last meeting", ascending: false, sections: []) }
                    row("sort chip, ascending") { TranscriberSortChip(itemID: "gallery-sort-chip-asc", title: "Name", ascending: true, sections: []) }
                    row("slider, medium") { TranscriberSlider(values: FolderIconSize.allCases, selection: .constant(.medium), label: "Icon size", valueLabel: { $0.label }) }
                    row("header path bar with slider") {
                        TranscriberPathBar(crumbs: [root, clients, halvik], meta: "5 meetings · 2h 10m",
                                      history: FolderBrowserHistory(location: .folder(4), back: [.all], forward: []),
                                      onOpen: { _ in }, onBack: {}, onForward: {},
                                      menuSections: { pathMenu($0) }) {
                            TranscriberSlider(values: FolderIconSize.allCases, selection: .constant(.medium), label: "Icon size",
                                         valueLabel: { $0.label }, trackWidth: FolderIconSize.medium.width)
                        }.frame(width: rem(680))
                    }
                })
            },
            gallery("today-card-action-rows-rest", "Today card action rows at rest at band width: live Stop row and upcoming Join only row with the capture mode control, and the same meeting when nothing records, which reads Interrupted and has no Stop", width: 960) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("live and upcoming") { todayActionBand(forced: .rest) }
                    row("interrupted") { todayActionBand(forced: .rest, isRecordingActive: false) }
                })
            },
            gallery("today-card-action-rows-hover", "Today card action rows forced to hover: 6 percent fill on the live Stop row and the upcoming Join only row", width: 960) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("hover") { todayActionBand(forced: .hover) }
                })
            },
            gallery("today-card-action-rows-pressed", "Today card action rows forced to pressed: 11 percent fill and 2 percent compression on the live Stop row and the upcoming Join only row", width: 960) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("pressed") { todayActionBand(forced: .pressed) }
                })
            },
            gallery("today-card-action-rows-focused", "Today card action rows forced to focused: the focus ring on the live Stop row and the upcoming Join only row, with one ring around each capture mode switch", width: 960) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("focused") { todayActionBand(forced: .focused) }
                })
            },
            gallery("icon-button", "Icon buttons: every size and tone, quiet enabled and disabled, plus rest, hover, pressed, focused, disabled and selected") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    ForEach([TranscriberIconButtonStyle.Size.compact, .regular, .large], id: \.self) { size in
                        row("size \(size)") {
                            HStack(spacing: rem(8)) {
                                Button {} label: { TranscriberIcon(.plus, size: rem(size.glyph)) }.buttonStyle(.transcriberIcon(size: size))
                                Button {} label: { TranscriberIcon(.pencilSimple, size: rem(size.glyph)) }.buttonStyle(.transcriberIcon(size: size, tone: .raised))
                                Button {} label: { TranscriberIcon(.gearSix, size: rem(size.glyph)) }.buttonStyle(.transcriberIcon(size: size, tone: .secondary))
                                Button {} label: { TranscriberIcon(.play, size: rem(size.glyph), weight: .state) }.buttonStyle(.transcriberIcon(size: size, tone: .primary, shape: .circle))
                                Button {} label: { TranscriberIcon(.x, size: rem(size.glyph)) }.buttonStyle(.transcriberIcon(size: size)).disabled(true)
                            }
                        }
                    }
                    row("states") { forcedRow("icon") { Button {} label: { TranscriberIcon(.plus, size: TranscriberTheme.glyphMedium) }.buttonStyle(.transcriberIcon()) } }
                })
            },
            gallery("icon-label", "Icon labels at the three control sizes") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    ForEach([TranscriberIconButtonStyle.Size.compact, .regular, .large], id: \.self) { size in
                        row("size \(size)") {
                            Label { Text("Summarize") } icon: { TranscriberIcon(.sparkle, size: rem(size.glyph)) }
                                .labelStyle(.transcriberIconLabel(size: size))
                        }
                    }
                })
            },
            gallery("avatar", "Avatars at row and header sizes, with the wide initials MW at row size to prove they shrink to fit the circle") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("row") { HStack(spacing: rem(8)) { ForEach(["Avery Quinn", "Jordan Vale", "Sam Ortega", "Milo Winter"], id: \.self) { TranscriberAvatar(name: $0) } } }
                    row("header") { TranscriberAvatar(name: "Avery Quinn", size: 32, fontSize: 12) }
                })
            },
            gallery("sheet-footer", "Sheet footers: the 60 point bar with leading status and trailing actions, the 50 point picker bar at a 16 point inset and the 50 point review bar at a 20 point inset", width: 640) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(14)) {
                    footerSample("60 point, status and actions") {
                        TranscriberSheetFooter(height: 60) {
                            TranscriberIcon(.lockSimple, size: TranscriberTheme.glyphSmall)
                                .foregroundStyle(TranscriberTheme.textSecondary)
                            Text("Imported meetings stay on this Mac")
                                .font(TranscriberTheme.caption())
                                .foregroundStyle(TranscriberTheme.textSecondary)
                            Spacer(minLength: TranscriberTheme.spacing8)
                            Button {} label: { TranscriberSheetActionLabel("Cancel") }
                                .buttonStyle(.transcriber(.secondary))
                            Button {} label: { TranscriberSheetActionLabel("Choose ZIP or CSV…") }
                                .buttonStyle(.transcriber(.primary))
                        }
                    }
                    footerSample("50 point, picker inset and actions") {
                        TranscriberSheetFooter(height: 50, horizontalPadding: TranscriberTheme.spacing16) {
                            Spacer(minLength: 0)
                            Button {} label: { TranscriberSheetActionLabel("Cancel") }
                                .buttonStyle(.transcriber(.secondary))
                            Button {} label: { TranscriberSheetActionLabel("Assign") }
                                .buttonStyle(.transcriber(.primary))
                        }
                    }
                    footerSample("50 point, review inset and action") {
                        TranscriberSheetFooter(height: 50, horizontalPadding: TranscriberTheme.spacing20) {
                            Spacer(minLength: 0)
                            Button {} label: { TranscriberSheetActionLabel("Cancel") }
                                .buttonStyle(.transcriber(.secondary))
                        }
                    }
                })
            },
            gallery("divider", "Dividers: surface and list tone, horizontal and vertical", width: 480) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("surface horizontal") { TranscriberDivider().frame(width: rem(240)) }
                    row("list horizontal") { TranscriberDivider(tone: .list).frame(width: rem(240)) }
                    row("vertical") { HStack(spacing: rem(12)) { Text("One"); TranscriberDivider(orientation: .vertical).frame(height: rem(18)); Text("Two") } }
                })
            },
            gallery("key-cap", "Key caps: inline, chip, preview resting and preview pressed with the board widths and the glyph and name slots, the raised prompt size around a configured binding, plus shortcut hints") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("key cap") { TranscriberKeyCap(glyph: "\u{2318}\u{21E7}M") }
                    row("chip") { HStack(spacing: rem(8)) { TranscriberKeyCap(glyph: "fn", style: .chip); TranscriberKeyCap(glyph: "\u{2303} Control", style: .chip); TranscriberKeyCap(glyph: "\u{2325} Right Option", style: .chip) } }
                    row("preview") { HStack(spacing: rem(6)) { TranscriberKeyCap(glyph: "\u{2318}", name: "command", width: 76, style: .preview); TranscriberKeyCap(glyph: "", name: nil, width: 188, style: .preview); TranscriberKeyCap(glyph: "\u{2318}", name: "command", width: 76, style: .preview); TranscriberKeyCap(glyph: "\u{2325}", name: "option", width: 64, style: .preview, isPressed: true); TranscriberKeyCap(glyph: "\u{2303}", name: "control", width: 60, style: .preview) } }
                    row("shortcut hint") { TranscriberShortcutHint(shortcut: TranscriberShortcut("k", .command)) }
                    row("prompt") { TranscriberKeyCap(glyph: "\u{2325} Right Option", size: .prompt) }
                })
            },
            gallery("shortcut-hint", "Shortcut hints for the Return, Escape and Command-K keys, the chip style and the spaced onboarding glyphs") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("inline") { HStack(spacing: rem(12)) {
                        TranscriberShortcutHint(shortcut: .returnKey)
                        TranscriberShortcutHint(shortcut: .escape)
                        TranscriberShortcutHint(shortcut: TranscriberShortcut("k", .command))
                    } }
                    row("chip, spaced") { HStack(spacing: rem(8)) {
                        TranscriberShortcutHint(shortcut: MeetingsBottomEdge.todayShortcut, style: .chip, spaced: true)
                        TranscriberShortcutHint(shortcut: MeetingsBottomEdge.askShortcut, style: .chip, spaced: true)
                        TranscriberShortcutHint(shortcut: MeetingsBottomEdge.actionsShortcut, style: .chip, spaced: true)
                    } }
                })
            },
            gallery("editor", "Multiline editor chrome: rest, focused and invalid") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("rest") { TextEditor(text: .constant("Draft notes")).frame(height: rem(44)).transcriberEditor(isFocused: false) }
                    row("focused") { TextEditor(text: .constant("Draft notes")).frame(height: rem(44)).transcriberEditor(isFocused: true) }
                    row("invalid") { TextEditor(text: .constant("")).frame(height: rem(44)).transcriberEditor(isFocused: false, isInvalid: true) }
                })
            },
            gallery("pane-header", "Pane header with a leading glyph, title, subtitle and accessory badge, the 24 over 14 setup heading, and the full-width page header with its hairline, leading icon and trailing chip", width: 760) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(16)) {
                    TranscriberPaneHeader(
                        title: "Parakeet",
                        subtitle: "Downloaded · 660 MB",
                        leading: { TranscriberIcon(.microphone, size: TranscriberTheme.glyphLarge).foregroundStyle(TranscriberTheme.textSecondary) },
                        accessory: { TranscriberBadge(text: "Recommended", tone: .neutral, neutralInk: TranscriberTheme.textSecondary) }
                    )
                    TranscriberPaneHeader(title: "Unavailable model", subtitle: "Not available to download",
                                     titleInk: TranscriberTheme.textTertiary)
                    TranscriberPaneHeader(title: "Set up access on your Mac", subtitle: "You can change these permissions later in System Settings.",
                                     subtitleInk: TranscriberTheme.textSecondary, style: .setup)
                    TranscriberPaneHeader(
                        title: "Dictations",
                        fixedHeight: TranscriberPaneHeaderMetrics.pageHeight,
                        horizontalInset: TranscriberPageGrid.gutter,
                        showsBottomHairline: true,
                        trailing: AnyView(
                            TranscriberBadge(text: "Experimental", tone: .neutral,
                                        neutralInk: TranscriberTheme.textSecondary)
                        ),
                        leading: {
                            // A dictation draws the microphone, as the Dictations page bar does.
                            TranscriberStoredIcon(symbol: "mic", size: TranscriberTheme.glyphLarge)
                                .foregroundStyle(TranscriberTheme.textPrimary)
                        },
                        accessory: { EmptyView() }
                    )
                })
            },
            noticeGallery,
            gallery("menu-label", "Menu labels: chip and inline at both sizes, with and without a chevron") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("chip") { Text("All meetings").transcriberMenuLabel(variant: .chip) }
                    row("inline") { Text("Sort by").transcriberMenuLabel() }
                    row("compact") { Text("View").transcriberMenuLabel(variant: .chip, size: .compact) }
                    row("no chevron") { Text("English").transcriberMenuLabel(showsChevron: false) }
                })
            },
            gallery("search-bar", "Search bar with count and a scope chip", width: 760) { _ in
                AnyView(GallerySearchBar())
            },
            gallery("search-field", "Search field empty, filled and with a clear button", width: 520) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("empty") { TextField("", text: .constant("")).textFieldStyle(.plain).transcriberField("Search meetings", value: "", isFocused: false, leadingSymbol: "magnifyingglass", chrome: .bare) }
                    row("filled") { TextField("", text: .constant("launch")).textFieldStyle(.plain).transcriberField("Search meetings", value: "launch", isFocused: false, leadingSymbol: "magnifyingglass", chrome: .bare) }
                })
            },
            gallery("scope-chip", "Scope chip label and chrome") { _ in
                AnyView(HStack(spacing: rem(12)) {
                    TranscriberScopeChipLabel(title: "All meetings").transcriberScopeChip()
                    TranscriberScopeChipLabel(title: "This folder").transcriberPanelChip()
                })
            },
            gallery("section-header", "List section header plain, with count and collapsed", width: 420) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(8)) {
                    TranscriberListSectionHeader(title: "Today")
                    TranscriberListSectionHeader(title: "Finished", count: 3)
                    TranscriberListSectionHeader(title: "Client projects", count: 2, isCollapsed: true, onToggle: {})
                })
            },
            gallery("setting-control", "The real setting control rendered from its definition, in the form card row the Settings page uses", width: 520) { fixture in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    SettingsRow(label: "Sound effects", controlWidth: nil) {
                        TranscriberSettingControl(controller: fixture.controller, id: "sound")
                    }
                    SettingsRow(label: "Pause media during dictation", controlWidth: nil) {
                        TranscriberSettingControl(controller: fixture.controller, id: "pause_media")
                    }
                    SettingsRow(label: "Save meeting recordings") {
                        TranscriberSettingControl(controller: fixture.controller, id: "recording_policy")
                    }
                }
                .environment(\.settingsGroupStyle, .formCard)
                .environment(\.transcriberSettingDefinitions, fixture.controller.settingsDefinitions()))
            },
            gallery("player-controls", "Player controls: playing and paused, enabled and disabled", width: 900) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("playing") { TranscriberPlayerControls(isPlaying: true, isEnabled: true, onTogglePlayback: {}, onSkipBack: {}, onSkipForward: {}) }
                    row("paused") { TranscriberPlayerControls(isPlaying: false, isEnabled: true, onTogglePlayback: {}, onSkipBack: {}, onSkipForward: {}) }
                    row("disabled") { TranscriberPlayerControls(isPlaying: false, isEnabled: false, onTogglePlayback: {}, onSkipBack: {}, onSkipForward: {}) }
                    row("states") { forcedRow("play") {
                        TranscriberPlayerControls(isPlaying: false, isEnabled: true, onTogglePlayback: {}, onSkipBack: {}, onSkipForward: {})
                    } }
                })
            },
            gallery("floating-glass-button", "Floating glass button: rest, hover, pressed, focused, disabled and selected states") { _ in
                AnyView(forcedRow("glass") {
                    Button {} label: { Text("Sidebar").padding(.horizontal, rem(12)).frame(minHeight: rem(28)) }
                        .buttonStyle(TranscriberFloatingGlassButtonStyle())
                })
            },
            gallery("keyed-segments", "Keyed segments with number key caps") { _ in AnyView(GalleryKeyedSegments()) },
            gallery("underline-tabs", "Underline tabs with a selected tab and shortcut cap") { _ in AnyView(GalleryUnderlineTabs()) },
            gallery("toolbar-tabs", "Toolbar tabs with a count badge, a dot badge and selection: at their own width, sharing the row's width, and sharing it with the selection hidden during a search") { _ in AnyView(GalleryToolbarTabs()) },
            gallery("settings-form-skeleton", "Settings form skeleton: a heading bar over a card of row bars for each of the first two groups") { _ in
                AnyView(SettingsFormSkeleton())
            },
            gallery("stepped-slider", "Stepped slider at its middle step and in its unset Provider default state") { _ in AnyView(GallerySteppedSlider()) },
            gallery("pop-up-button", "Pop-up button closed at its current value and disabled") { _ in AnyView(GalleryPopUpButton()) },
            gallery("tile-grid", "Tile grid with media, label and meta slots") { _ in AnyView(GalleryTileGrid()) },
            gallery("date-field", "Date field with its calendar button, at its own width and filling a form column") { _ in AnyView(GalleryDateField()) },
            gallery("calendar", "Calendar panel with month header, weekday row and day grid") { _ in AnyView(GalleryCalendarPanel()) },
            gallery("sidebar-overlay", "The sidebar overlay as the window draws it: the full sidebar in its overlay form with the esc key cap and close mark in its title, Start meeting and the fixture rows, over the page dimmed by the scrim, starting below the titlebar", width: 640) { fixture in
                fixture.show(.meetings)
                return AnyView(GallerySidebarOverlay(fixture: fixture))
            },
            gallery("search-highlight", "The shared search highlight: textPrimary at medium weight on the searchHighlight background for a plain query, explicit ranges and attributed content") { _ in
                let plain = "Ship the Quillet beta, quillet."
                var linked = AttributedString("Read the beta notes before Friday")
                linked[linked.range(of: "beta")!].link = URL(string: "https://example.invalid/beta")
                return AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("plain query") { TranscriberSearchHighlight(plain, terms: ["quillet", "beta"], font: TranscriberTheme.callout()) }
                    row("explicit range") { TranscriberSearchHighlight(plain, explicitRanges: [plain.range(of: "Quillet")!], font: TranscriberTheme.callout()) }
                    row("attributed content") { TranscriberSearchHighlight(attributed: linked, terms: ["beta", "notes"], font: TranscriberTheme.callout()).font(TranscriberTheme.callout()) }
                    row("no match") { TranscriberSearchHighlight("Ship the Quillet beta", terms: ["zebra"], font: TranscriberTheme.callout()) }
                })
            },
            gallery("line-numbered-editor", "Line-numbered editor with a gutter of line numbers beside a hairline rule, a monospaced text area stepping at the gutter's pitch, an error line band marked in the destructive ink, and the read-only copy a starter shows", width: 820) { _ in
                AnyView(GalleryLineNumberedEditor())
            },
            gallery("sample-notes-preview", "Reading-type sample notes card with its Sample meeting caption and sample switch, title, date, avatar stack and attendee names, Summary, numbered Decisions and checkbox Action items with owners") { _ in
                AnyView(
                    TranscriberSampleNotesPreview(
                        content: MeetingTemplatesPageLogic.sampleNotesContent(
                            fixture: MeetingTemplateSkeleton.fixturePlanningSession),
                        choice: SampleNotesChoice(options: MeetingTemplateSkeleton.fixtures.map(\.id),
                                                  selection: .constant(MeetingTemplateSkeleton.fixturePlanningSession.id),
                                                  title: { MeetingTemplatesPageLogic.previewSampleTitle(for: $0) }))
                        .frame(width: rem(620))
                )
            },
            gallery("stats-line", "The shared stats line family: the figures with an Insights link, the Privacy switch and the persistent Privacy note while on") { fixture in
                fixture.appState.privateMode = true
                return AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("figures") { TranscriberStatsLine(
                        stats: ActivityStatsLogic.stats(dictation: DictationStats(totalWords: 93, totalSessions: 8,
                                                                                   averageWordsPerSession: 12, averageWPM: 73,
                                                                                   currentStreakDays: 0, longestStreakDays: 0),
                                                        meetings: MeetingStats(totalWords: 1_200, totalMeetings: 37, averageWPM: 120),
                                                        showsMeetings: true),
                        onSelect: { _ in }) }
                    row("privacy on") { VStack(alignment: .leading, spacing: rem(6)) {
                        TranscriberPrivacyControl(appState: fixture.appState, controller: fixture.controller)
                        TranscriberPrivacyNote()
                    } }
                })
            },
            gallery("selection-plate", "The hover and selected plates behind a keyboard list row") { _ in
                AnyView(selectionPlateRows)
            },
            // The same plates under Increase Contrast, drawn at 100 and 150 like every gallery,
            // so the selected row's outline is proven at its stronger edge.
            increasedContrast(gallery("selection-plate-contrast", "The hover and selected plates behind a keyboard list row under Increase Contrast: the selected outline draws at its stronger edge") { _ in
                AnyView(selectionPlateRows)
            }),
            gallery("list-row", "List rows with title, subtitle, excerpt and highlight slots, a subtitle below the title, a secondary meta line under the title with the chat history semibold title, selected and plain, the setup rows with status, action, hint and chip cap accessories and a trailing view, and the meter, stat and percent accessories in a ranked breakdown row", width: 900) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("plain") { TranscriberListRow(icon: .symbol("waveform"), title: "Quillet roadmap", subtitle: "Ship the Quillet beta", isSelected: false, onSelect: {}, onActivate: {}).frame(width: rem(520)) }
                    row("highlighted") { TranscriberListRow(icon: .symbol("waveform"), title: "Quillet roadmap", subtitle: "Ship the Quillet beta", excerpt: "The Quillet beta is ready", titleHighlights: ["quillet"], subtitleHighlights: ["beta"], excerptHighlights: ["quillet", "beta"], isSelected: true, onSelect: {}, onActivate: {}).frame(width: rem(520)) }
                    row("meta line") { TranscriberListRow(icon: nil, title: "Quarterly planning follow-ups", metaLine: "2 messages · 09:34", metaLineHighlights: ["2"], titleHighlights: ["plan"], titleWeight: .semibold, isSelected: true, onSelect: {}, onActivate: {}).frame(width: rem(268)) }
                    row("subtitle below title") { TranscriberListRow(icon: .symbol("doc.text"), title: "Quillet structured review", subtitle: "Default for new meetings", subtitleBelowTitle: true, isSelected: true, onSelect: {}, onActivate: {}).frame(width: rem(520)) }
                    row("setup, allowed") { TranscriberListRow(icon: .symbol(OnboardingSetupState.permissionIcon(.microphone)), title: "Microphone", subtitle: "Hear your voice for dictation and meetings.", accessories: [.status("Allowed", symbol: "checkmark", tone: .success)], isSelected: false, layout: .setup, onSelect: {}, onActivate: {}).frame(width: rem(540)) }
                    row("setup, action") { TranscriberListRow(icon: .symbol(OnboardingSetupState.permissionIcon(.screenRecording)), title: "Screen Recording", subtitle: "Capture other speakers’ audio in calls.", accessories: [.status("Off", symbol: nil, tone: .neutral), .action("Allow access")], isSelected: false, layout: .setup, onAccessoryAction: {}, onSelect: {}, onActivate: {}).frame(width: rem(540)) }
                    row("setup, trailing") { TranscriberListRow(icon: .symbol("keyboard"), title: "Dictate into any app", subtitle: "Hold to speak, then release to paste.", isSelected: false, layout: .setup, trailing: AnyView(HStack(spacing: rem(8)) { Text("Hold").font(TranscriberTheme.font(size: 12, weight: .medium)).foregroundStyle(TranscriberTheme.textSecondary); TranscriberKeyCap(glyph: "\u{2325} Right Option", style: .chip) }), onSelect: {}, onActivate: {}).frame(width: rem(540)) }
                    row("meter") { TranscriberListRow(icon: .symbol("note.text"), title: "Notes", titleColumnWidth: 136, accessories: [.meter(74.0 / 184.0, label: "Notes meter, 40%"), .stat("74"), .percent("40%")], isSelected: false, onSelect: {}, onActivate: {}).frame(width: rem(520)) }
                    row("folded") { TranscriberListRow(icon: .symbol("square.grid.2x2"), title: "Other apps", titleColumnWidth: 136, accessories: [.meter(11.0 / 184.0, label: "Other apps meter, 6%"), .stat("11"), .percent("6%")], isSelected: false, onSelect: {}, onActivate: {}).frame(width: rem(520)) }

                })
            },
            gallery("model-picker-header", "Pinned current model header above the model picker results with its label and model name", width: 460) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    TranscriberModelPickerHeader(label: "Current model", name: "Claude Opus 5.5").frame(width: rem(420))
                    TranscriberModelPickerHeader(label: "Current model", name: "A longer model name that stays on one line").frame(width: rem(420))
                })
            },
            gallery("setup-steps", "The Setup rail: the coral diamond waveform mark, Transcriber wordmark, Setup count 4–5 of 8, completed, current and shared-current rows and the On this Mac privacy block", width: 260) { _ in
                AnyView(TranscriberSetupSteps(model: TranscriberSetupStepsModel(activeSteps: TranscriberSetupStep.allCases, currentStep: .permissions)).frame(height: rem(560)))
            },
            gallery("avatar-stack", "Overlapping person avatars with the overflow count") { _ in
                let names = SampleLibrary.people + ["Riley Marsh", "Casey Lindqvist"]
                let links = names.map { name in
                    TranscriberPersonLink(person: MeetingParticipantDraft(participantIdentifier: name, displayName: name),
                                     card: { TranscriberPersonCard(name: name, count: 3, last: nil, folders: []) },
                                     open: {}, filter: {}, rename: {})
                }
                return AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("three") { TranscriberAvatarStack(links: Array(links.prefix(3)), meetingID: 1) }
                    row("overflow") { TranscriberAvatarStack(links: links, meetingID: 1) }
                    row("reading") { TranscriberDecorativeAvatarStack(names: names) }
                })
            },
            gallery("icon", "Phosphor icons at the four glyph sizes and the three weights") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("sizes") { HStack(spacing: rem(16)) {
                        TranscriberIcon(.magnifyingGlass, size: TranscriberTheme.glyphSmall)
                        TranscriberIcon(.folderSimple, size: TranscriberTheme.glyphMedium)
                        TranscriberIcon(.microphone, size: TranscriberTheme.glyphLarge)
                        TranscriberIcon(.waveform, size: TranscriberTheme.glyphDisplay, weight: .display)
                    }.foregroundStyle(TranscriberTheme.textSecondary) }
                    row("weights") { HStack(spacing: rem(16)) {
                        TranscriberIcon(.check, size: TranscriberTheme.glyphLarge)
                        TranscriberIcon(.checkCircle, size: TranscriberTheme.glyphLarge, weight: .state)
                        TranscriberIcon(.warning, size: TranscriberTheme.glyphLarge, weight: .state)
                    }.foregroundStyle(TranscriberTheme.textPrimary) }
                })
            },
            gallery("stored-icon", "Stored-name icons mapped through the shared Phosphor translation, with a labelled glyph") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("symbols") { HStack(spacing: rem(16)) {
                        TranscriberStoredIcon(symbol: "mic", size: TranscriberTheme.glyphLarge)
                        TranscriberStoredIcon(symbol: "magnifyingglass", size: TranscriberTheme.glyphLarge)
                        TranscriberStoredIcon(symbol: "folder", size: TranscriberTheme.glyphLarge)
                        TranscriberStoredIcon(symbol: "trash", size: TranscriberTheme.glyphLarge)
                    }.foregroundStyle(TranscriberTheme.textSecondary) }
                    row("labelled") {
                        HStack(spacing: rem(8)) {
                            TranscriberStoredIcon(symbol: "mic", size: TranscriberTheme.glyphLarge, label: "Microphone")
                            Text("Microphone").font(TranscriberTheme.callout()).foregroundStyle(TranscriberTheme.textPrimary)
                        }
                    }
                })
            },
            gallery("context-menu", "The context menu served by the shared panel: grouped actions with a destructive delete", width: 400) { _ in
                AnyView(TranscriberActionPanel(sections: [
                    TranscriberActionSection(id: "item", title: "Meeting", actions: [
                        TranscriberAction(id: "open", title: "Open meeting", symbol: "arrow.up.right.square", shortcut: .returnKey),
                        TranscriberAction(id: "rename", title: "Rename…", symbol: "pencil", shortcut: MeetingsBottomEdge.renameShortcut),
                        TranscriberAction(id: "delete", title: "Delete meeting…", symbol: "trash", shortcut: MeetingsBottomEdge.deleteShortcut, role: .destructive),
                    ]),
                ], selectedID: "open", query: .constant(""), onRun: { _ in }))
            },
            gallery("overlay-dismiss-layer", "The shared dismiss layer behind an overlay panel, closed by an outside click or Escape") { _ in
                AnyView(ZStack {
                    TranscriberOverlayDismissLayer(isActive: false, protectedFrame: { size in
                        CGRect(x: 0, y: 0, width: min(220, size.width), height: size.height)
                    }, onDismiss: { _ in })
                    VStack(alignment: .leading, spacing: rem(6)) {
                        Text("Overlay panel").font(TranscriberTheme.headline()).foregroundStyle(TranscriberTheme.textPrimary)
                        Text("Escape or a click outside dismisses the overlay and returns focus to its opener.").font(TranscriberTheme.caption()).foregroundStyle(TranscriberTheme.textSecondary)
                    }.padding(TranscriberTheme.spacing12).frame(width: rem(220), alignment: .leading).background(TranscriberTheme.backgroundRaised)
                }.frame(width: rem(320), height: rem(140)).background(TranscriberTheme.backgroundBase))
            },
            gallery("slider", "Slider steps at its three icon sizes") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("small") { TranscriberSlider(values: FolderIconSize.allCases, selection: .constant(.small), label: "Icon size", valueLabel: { $0.label }) }
                    row("medium") { TranscriberSlider(values: FolderIconSize.allCases, selection: .constant(.medium), label: "Icon size", valueLabel: { $0.label }) }
                    row("large") { TranscriberSlider(values: FolderIconSize.allCases, selection: .constant(.large), label: "Icon size", valueLabel: { $0.label }) }
                })
            },
            gallery("sort-chip", "Sort chips for a descending date and an ascending name") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("descending") { TranscriberSortChip(itemID: "gallery-sort-chip", title: "Last meeting", ascending: false, sections: []) }
                    row("ascending") { TranscriberSortChip(itemID: "gallery-sort-chip-asc", title: "Name", ascending: true, sections: []) }
                })
            },
            gallery("columns-browser", "The column browser with folder columns and a selected row") { _ in
                let root = FolderBrowserColumn(id: "root", title: "Meetings", entries: FolderBrowserEntries(allCount: 4))
                let clients = FolderBrowserColumn(id: "folder-4", title: "Clients", entries: FolderBrowserEntries(allCount: nil))
                return AnyView(TranscriberBrowserColumns(columns: [root, clients], width: rem(520)) { column, _ in
                    VStack(alignment: .leading, spacing: 0) {
                        Text(column.title).font(TranscriberTheme.metadata()).foregroundStyle(TranscriberTheme.textTertiary).padding(.horizontal, rem(10)).padding(.vertical, rem(6))
                        FolderBrowserColumnRow(symbol: "folder", title: column.id == "root" ? "Clients" : "Halvik", trailing: column.id == "root" ? "12" : "0", latest: column.id == "root" ? "Roadmap review, Today" : "No meetings", showsChevron: true, isSelected: column.id == "folder-4", onSelect: {}, onOpen: {})
                    }
                }.frame(width: rem(520), height: rem(180)))
            },
            gallery("path-bar", "Path bar at rest, with the pointer on a folder part, with the pointer on the caret after the first part, with the keyboard on a part, with its middle folded and on a narrow row", width: 1040) { _ in
                let root = FolderBrowserCrumb(kind: .root, title: "Meetings", symbol: "person.wave.2", isLocation: true, hasMenu: true)
                let clients = FolderBrowserCrumb(kind: .folder(4), title: "Clients", symbol: "folder", isLocation: true, hasMenu: true)
                let halvik = FolderBrowserCrumb(kind: .folder(5), title: "Halvik", symbol: "folder", isLocation: true, hasMenu: false)
                let meeting = FolderBrowserCrumb(kind: .meeting(9), title: "Quarterly planning", symbol: "waveform", isLocation: false, hasMenu: false)
                @MainActor func bar(_ width: CGFloat, _ crumbs: [FolderBrowserCrumb],
                         _ forced: (id: String, state: TranscriberForcedInteractionState)? = nil) -> some View {
                    TranscriberPathBar(crumbs: crumbs, meta: "5 meetings · 2h 10m",
                                  history: FolderBrowserHistory(location: .folder(5), back: [.all], forward: []),
                                  forcedState: forced, onOpen: { _ in }, onBack: {}, onForward: {},
                                  menuSections: { pathMenu($0) }) { EmptyView() }.frame(width: rem(width))
                }
                let path = [root, clients, halvik, meeting]
                return AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("rest") { bar(680, path) }
                    row("part hover") { bar(680, path, (clients.id, .hover)) }
                    row("caret hover") { bar(680, path, ("caret-root", .hover)) }
                    row("part focus") { bar(680, path, (clients.id, .focused)) }
                    row("folder to open") { bar(680, [root, FolderBrowserCrumb(kind: .folder(4), title: "Clients", symbol: "folder", isLocation: false, hasMenu: true)]) }
                    row("folded") { bar(500, path, ("hidden", .hover)) }
                    row("narrow") { bar(380, path) }
                })
            },
            gallery("form-section-header", "Form section headers with a caption, an optional note and a help line") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("plain") { TranscriberFormSectionHeader("Instructions", caption: "What the model should write and how", help: "Sent with every summary. Write the sections you want.").frame(width: rem(460)) }
                    row("note") { TranscriberFormSectionHeader("Output layout", help: "The exact headings and order of the notes.", note: "Optional").frame(width: rem(460)) }
                })
            },
            gallery("callout", "Info and suggestion callouts with optional trailing actions") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("info") { TranscriberCallout(TranscriberCallout.lead("Starters are read-only.", "Duplicate one to change it.")).frame(width: rem(460)) }
                    row("suggestion") { TranscriberCallout(Text("Your instructions contain 3 headings."), tone: .suggestion) {
                        Button {} label: { Text("Create layout").font(TranscriberTheme.font(size: 12, weight: .medium)).padding(.horizontal, rem(10)).frame(minHeight: rem(28)) }.buttonStyle(.transcriber(.secondary))
                    }.frame(width: rem(460)) }
                })
            },
            gallery("tag-group", "Insert tag groups for the app and model template tokens, and the count trigger for three or more tags") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("app") { TranscriberTagGroup(title: "Filled by the app", tags: MeetingTemplatePlaceholder.appFilled.map { TranscriberTagGroup.Tag(id: $0.rawValue, label: $0.token) }) { _ in } }
                    row("model") { TranscriberTagGroup(title: "Written by the model", tags: MeetingTemplatePlaceholder.modelFilled.map { TranscriberTagGroup.Tag(id: $0.rawValue, label: $0.token, symbol: "sparkle") }) { _ in } }
                    row("count trigger") { TranscriberTagGroup(tags: ["Clients", "Product", "Team"].map { TranscriberTagGroup.Tag(id: $0, label: $0) }, onOpen: {}).frame(width: rem(260)) }
                })
            },
            gallery("popover-title", "Popover titles with and without a detail line") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("title") { TranscriberPopoverTitle(title: "Icon", detail: "Checklist").frame(width: rem(260), alignment: .leading) }
                    row("plain") { TranscriberPopoverTitle(title: "Meeting").frame(width: rem(260), alignment: .leading) }
                })
            },
            gallery("pull-down-button", "Pull-down menu buttons with their chip label") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("pull-down") { TranscriberMenuButton(itemID: "gallery-pull-down", title: "Start from a starter", sections: []) }
                    row("quiet") { TranscriberMenuButton(itemID: "gallery-pull-down-quiet", title: "Sort by", sections: [], kind: .quiet) }
                })
            },
            gallery("trigger-chrome", "The three trigger faces, field, chip and bare, each at rest, hovered, pressed, open and focused, then disabled", width: 900) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    ForEach(TranscriberTriggerFace.allCases, id: \.self) { face in
                        row("\(face)") {
                            HStack(spacing: rem(12)) {
                                ForEach([TranscriberForcedInteractionState.rest, .hover, .pressed, .focused, .disabled], id: \.self) { state in
                                    triggerSample(face).environment(\.transcriberForcedInteractionState, state)
                                }
                                triggerSample(face, isOpen: true)
                            }
                        }
                    }
                })
            },
            gallery("menu-trigger", "Menu triggers with chip and inline labels") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("chip") { TranscriberMenuTrigger(itemID: "gallery-menu-trigger", title: "All meetings", sections: []) { Text("All meetings").transcriberMenuLabel(variant: .chip) } }
                    row("inline") { TranscriberMenuTrigger(itemID: "gallery-menu-trigger-inline", title: "Sort by", sections: []) { Text("Sort by").transcriberMenuLabel() } }
                })
            },
            gallery("panel-button", "Panel buttons that open the shared menu panel") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("chip") { TranscriberPanelButton(title: "All meetings", sections: []) { Text("All meetings").transcriberMenuLabel(variant: .chip) } }
                    row("bar action") { TranscriberPanelButton(title: "Actions", sections: [], kind: .secondary) { Text("Actions").padding(.horizontal, rem(10)).frame(minHeight: rem(26)) } }
                })
            },
            gallery("time-link", "Time link pills: play, active play, seek, plain time and an hours span", width: 900) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("play") { TranscriberTimeLink(time: "08:24", verb: .play, action: {}) }
                    row("active") { TranscriberTimeLink(time: "08:24", verb: .play, isActive: true, action: {}) }
                    row("seek") { TranscriberTimeLink(time: "03:45", verb: .seek, action: {}) }
                    row("plain") { TranscriberTimeLink(time: "09:12") }
                    row("hours") { TranscriberTimeLink(time: "1:02:05", verb: .play, action: {}) }
                })
            },
            gallery("decision-row", "Decision rows: numbered decisions with source time links, a shared search highlight match and a row without a time", width: 760) { _ in
                AnyView(VStack(alignment: .leading, spacing: 0) {
                    TranscriberDecisionRow(index: "01", text: "Limit Friday's release to the six partner teams.", time: "03:45", onSeek: {})
                    TranscriberDecisionRow(index: "02", text: "Keep the old exporter available during migration.", time: "08:24", highlightTerms: ["exporter"], onSeek: {})
                    TranscriberDecisionRow(index: "03", text: "Review partner feedback on 24 October.", time: "20:36", onSeek: {})
                    TranscriberDecisionRow(index: "04", text: "A decision with no source time.")
                })
            },
            gallery("action-item-row", "Action item rows: open, completed and highlighted rows with fixed owner chips and due columns, a row with no metadata, and a narrow column where the owner and due stand under the text", width: 760) { _ in
                AnyView(VStack(alignment: .leading, spacing: 0) {
                    TranscriberActionItemRow(text: "Draft the release note", isDone: false, owner: "Avery Quinn", due: "Today", onToggle: {})
                    TranscriberActionItemRow(text: "Check dictionary import on a clean Mac", isDone: false, owner: "Jordan Vale", due: "Fri 10 Oct", onToggle: {})
                    TranscriberActionItemRow(text: "Schedule the feedback review", isDone: false, owner: "Sam Ortega", due: "Fri 24 Oct", highlightTerms: ["feedback"], onToggle: {})
                    TranscriberActionItemRow(text: "Confirm the six partner teams", isDone: true, owner: "Riley Park", due: "Done", onToggle: {})
                    TranscriberActionItemRow(text: "Plain task with no owner or due")
                    TranscriberActionItemRow(text: "Check dictionary import on a clean Mac", isDone: false, owner: "Jordan Vale", due: "Fri 10 Oct", onToggle: {}, layout: .stacked)
                        .frame(width: rem(243))
                        .padding(.top, rem(16))
                })
            },
            gallery("transcript-turn", "Transcript turns: saved speaker gutter rows, the active playing row, a cited row, a shared search highlight match and live turns with a partial ending", width: 760) { _ in
                AnyView(VStack(alignment: .leading, spacing: 0) {
                    TranscriberTranscriptTurn(time: "07:38", speaker: "Avery Quinn",
                                         text: "What happens if someone needs to get a file out halfway through the migration?")
                    TranscriberTranscriptTurn(time: "08:24", speaker: "Jordan Vale",
                                         text: "Let's keep the old exporter available until the migration is done.",
                                         highlightTerms: ["exporter"], isActive: true)
                    TranscriberTranscriptTurn(time: "08:41", speaker: "Avery Quinn",
                                         text: "Okay. I'll put both paths in the release note.", isCited: true)
                    TranscriberTranscriptTurn(time: nil, speaker: "Unknown speaker",
                                         text: "A line with no time keeps plain time.")
                    TranscriberTranscriptTurn(time: "20:12", speaker: "Jordan Vale",
                                         text: "We need the odd cases, like that workshop file.", layout: .live)
                    TranscriberTranscriptTurn(time: "21:04", speaker: "Avery Quinn",
                                         text: "Let's ask each team for one real project", layout: .live, isPartial: true)
                })
            },
            gallery("recording-bar", "Recording bar: the starting row with what it waits for and Cancel, then recording and paused states with the elapsed timer, capture mode label, waveform, Pause and Stop controls", width: 820) { _ in
                // The two modes as the real flow lists them, so the mode draws its caret and menu.
                func modeSections(current: MeetingCaptureMode) -> [TranscriberActionSection] {
                    [TranscriberActionSection(id: "capture-mode", title: TranscriberRecordingBarLogic.captureModeTitle,
                                              actions: MeetingCaptureModeControl.order.map { mode in
                        TranscriberAction(id: "capture-mode-\(mode.rawValue)", title: MeetingCaptureModeControl.segmentTitle(for: mode),
                                          symbol: MeetingCaptureModeControl.symbol(for: mode),
                                          subtitle: MeetingCaptureModeControl.sourceExplanation(for: mode),
                                          mark: mode == current ? .on : .off) {}
                    }, kind: .radio)]
                }
                return AnyView(VStack(alignment: .leading, spacing: rem(12)) {
                    TranscriberStartingBar(message: MeetingStartCopy.startQuestion) {}
                    TranscriberRecordingBar(elapsed: "21:09", isPaused: false, captureMode: "Live meeting",
                                            captureSymbol: MeetingCaptureModeControl.symbol(for: .call),
                                            captureSections: modeSections(current: .call), onMark: {}, onTogglePause: {}, onStop: {})
                    TranscriberRecordingBar(elapsed: "21:09", isPaused: true, captureMode: "In person",
                                            captureSymbol: MeetingCaptureModeControl.symbol(for: .inPerson),
                                            captureSections: modeSections(current: .inPerson), onMark: {}, onTogglePause: {}, onStop: {})
                }
                .environment(\.meetingRecordingRenderLevels, TranscriberRecordingBarLogic.sampleSpeech)
                .background(TranscriberTheme.backgroundBase))
            },
            gallery("context-rail", "Context rail: People talk time, Chapters with the active Export fallback row and In Product launch related meetings", width: 420) { _ in
                let people = ContextRailModel.people(from: [("Avery Quinn", 642), ("Jordan Vale", 500), ("Riley Park", 378), ("Sam Ortega", 256)] as [(name: String, seconds: Double)])
                let chapters = [
                    ContextRailModel.Chapter(title: "Partner feedback", seconds: 0),
                    ContextRailModel.Chapter(title: "Friday rollout", seconds: 225),
                    ContextRailModel.Chapter(title: "Export fallback", seconds: 504),
                    ContextRailModel.Chapter(title: "Dictionary import", seconds: 850),
                    ContextRailModel.Chapter(title: "Feedback window", seconds: 1_236),
                    ContextRailModel.Chapter(title: "Owners and next steps", seconds: 1_612),
                ]
                let related = ContextRailModel.relatedRows(from: [
                    (meetingID: 1, title: "Quillet partner check-in", startTime: "2025-10-07T10:00:00Z", durationSeconds: 1_440),
                    (meetingID: 2, title: "Beta readiness review", startTime: "2025-10-03T10:00:00Z", durationSeconds: 2_460),
                ] as [(meetingID: Int64, title: String, startTime: String, durationSeconds: Double)])
                let model = ContextRailModel(folderTitle: "Product launch", people: people, chapters: chapters, related: related)
                return AnyView(TranscriberContextRail(model: model, activeChapterID: chapters[2].id,
                                                 onSeekChapter: { _ in }, onOpenRelated: { _ in }, onOpenFolder: {})
                    .frame(width: rem(344), height: rem(640))
                    .background(TranscriberTheme.backgroundBase))
            },
            gallery("stat-strip", "Stat strip: four period cells with equally wide trends, regular and compact two by two, the last day of the last cell under the pointer with its whole tooltip, and the inline All time row", width: 1240) { _ in
                let items = InsightsPageLogic.periodItems(InsightsBoardFixture.wide)
                return AnyView(VStack(alignment: .leading, spacing: rem(12)) {
                    row("cells") { TranscriberStatStrip(items: items, size: .regular, layout: .cells, accessibilityLabel: "Period totals") }
                    row("hover") { TranscriberStatStrip(items: items, size: .regular, layout: .cells, accessibilityLabel: "Period totals",
                                                   restingTrend: items.last.map { ($0.id, $0.trend.count - 1) }) }
                    row("compact") { TranscriberStatStrip(items: items, size: .compact, layout: .cells, accessibilityLabel: "Period totals").frame(width: rem(640)) }
                    row("inline") { TranscriberStatStrip(items: InsightsPageLogic.lifetimeItems(InsightsBoardFixture.wide), layout: .inline,
                                                     title: "All time", titleSymbol: .clock, accessibilityLabel: "All time totals") }
                })
            },
            gallery("bar-chart", "Bar chart: Daily activity with thirty daily bars in the calendar's own word bands, the dashed grid and axis labels, the busiest bar crosshair, dot, date pill and tooltip and the footer line, then meetings per day in the cool ramp with a pinned day whose date pill replaces the tick label it would cut", width: 760) { _ in
                let snapshot = InsightsBoardFixture.wide
                let points = InsightsPageLogic.chartPoints(snapshot: snapshot, range: .thirtyDays, metric: .words)
                let meetings = InsightsPageLogic.chartPoints(snapshot: snapshot, range: .thirtyDays, metric: .meetings)
                let footer = InsightsPageLogic.busiestFooter(points: points, firstDictation: nil, now: snapshot.generatedAt, unitName: InsightsMetric.words.unitName)
                return AnyView(VStack(alignment: .leading, spacing: rem(12)) {
                    TranscriberBarChart(points: points, accessibilityLabel: "Daily words dictated chart", unitName: "words", restingIndex: 19)
                    HStack(spacing: rem(8)) {
                        TranscriberIcon(.chartBar, size: TranscriberTheme.glyphSmall).foregroundStyle(TranscriberTheme.textSecondary)
                        Text(footer.label).font(TranscriberTheme.captionMedium()).foregroundStyle(TranscriberTheme.textSecondary)
                        Text(footer.value).font(TranscriberTheme.font(size: 12, weight: .semibold)).foregroundStyle(TranscriberTheme.textPrimary)
                        Spacer()
                        Text(InsightsPageLogic.activeDaysCaption(active: InsightsPageLogic.activeDays(snapshot.dailyActivity, metric: .words), total: snapshot.dailyActivity.count))
                            .font(TranscriberTheme.captionMedium()).foregroundStyle(TranscriberTheme.textSecondary)
                    }
                    TranscriberBarChart(points: meetings, accessibilityLabel: "Daily meetings recorded chart", unitName: "meetings",
                                   ramp: .cool, pinned: .constant(meetings[12].date))
                })
            },
            gallery("calendar-heatmap", "Calendar heatmap: regular and compact numbered calendars on the five-step sequential scale with today outlined, the in-surface tooltip, the Fewer words to More legend and a paged long range", width: 620) { _ in
                let snapshot = InsightsBoardFixture.wide
                let calendar = InsightsBoardFixture.calendar
                let days = InsightsPageLogic.heatmapDays(snapshot)
                let peak = days[19].date
                return AnyView(VStack(alignment: .leading, spacing: rem(16)) {
                    row("regular") { TranscriberCalendarHeatmap(days: days, now: snapshot.generatedAt, calendar: calendar, size: .regular, showsLegend: true, restingDate: peak) }
                    row("compact") { TranscriberCalendarHeatmap(days: days, now: snapshot.generatedAt, calendar: calendar, size: .compact, showsLegend: true) }
                })
            },
            gallery("achievement-badge", "Achievement badge: a locked track, the first, third and last tier with their rings toward the next one, at tile size and at card size", width: 600) { _ in
                let badges = [(12, 0), (30, 1), (120, 3), (1_000, 6)].map { count, tiers in
                    Achievement(track: .meetings, count: count, unlockedTiers: tiers, unlocked: tiers > 0 ? InsightsBoardFixture.now : nil)
                }
                return AnyView(VStack(alignment: .leading, spacing: rem(16)) {
                    row("tile") { HStack(spacing: rem(24)) { ForEach(badges.indices, id: \.self) { AchievementBadge(badge: badges[$0]) } } }
                    row("card") { HStack(spacing: rem(24)) { ForEach(badges.indices, id: \.self) { AchievementBadge(badge: badges[$0], large: true) } } }
                })
            },
            gallery("achievement-card", "Achievement card: the celebration with its thank-you and support asks, and the detail card whose Share image waits for a period with activity", width: 960) { _ in
                let badges = InsightsBoardFixture.achievements(InsightsBoardFixture.wide)
                return AnyView(HStack(alignment: .top, spacing: rem(24)) {
                    AchievementCard(badge: badges.first { $0.track == .meetings }!, supportActions: [.githubStar, .buyMeCoffee], onSupport: { _ in },
                                    onDismiss: {}, onPrimary: {}, celebration: true)
                    AchievementCard(badge: badges.first { $0.track == .streak }!, supportActions: [], onSupport: { _ in }, onDismiss: {}, onPrimary: {},
                                    primaryUnavailable: InsightsPageLogic.shareUnavailableReason(canExport: false, isLoaded: true))
                })
            },
            gallery("achievement-gallery", "Achievement gallery: eight tracks in four columns with unlock dates and two locked tiles with their bars, then the narrow two columns", width: 1240) { _ in
                let badges = InsightsBoardFixture.achievements(InsightsBoardFixture.wide)
                return AnyView(VStack(alignment: .leading, spacing: rem(16)) {
                    AchievementGallery(badges: badges, onSelect: { _ in })
                    AchievementGallery(badges: badges, narrow: true, onSelect: { _ in }).frame(width: rem(624))
                })
            },
            gallery("sparkline", "Sparkline: the words dictated, words transcribed, meetings and pace trends in green, blue, violet and amber, the first at rest after its draw-in and the second with its hover dot and date and value tooltip", width: 420) { _ in
                let items = InsightsPageLogic.periodItems(InsightsBoardFixture.wide, calendar: InsightsBoardFixture.calendar).filter(\.showsTrend)
                return AnyView(VStack(alignment: .leading, spacing: rem(28)) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        HStack(spacing: rem(16)) {
                            Text(item.label).font(TranscriberTheme.captionMedium()).foregroundStyle(TranscriberTheme.textSecondary)
                                .frame(width: rem(140), alignment: .leading)
                            TranscriberSparkline(points: item.trend, color: item.trendColor, restingIndex: index == 1 ? 23 : nil)
                        }
                    }
                }
                .padding(.top, rem(28)))
            },
            gallery("donut-chart", "Donut chart: Meetings by type at rest with the total in the centre, then with Stand-up hovered so its slice grows and the other slices and legend rows dim", width: 560) { _ in
                let slices = InsightsPageLogic.meetingTypeSlices(InsightsPageLogic.meetingTypeRows(InsightsBoardFixture.wide))
                return AnyView(VStack(alignment: .leading, spacing: rem(24)) {
                    TranscriberDonutChart(slices: slices, caption: "Meetings")
                    TranscriberDonutChart(slices: slices, caption: "Meetings", restingHighlight: slices.first?.id)
                })
            },
            gallery("list-screen", "List screen shell: search bar, content and empty action bar", width: 760) { _ in
                AnyView(
                    TranscriberListScreen(search: {
                        // One row is drawn under the bar, so the bar counts one match.
                        GallerySearchBar(count: TranscriberMatchCount.label(1))
                    }, content: {
                        VStack(alignment: .leading, spacing: 0) {
                            TranscriberListSectionHeader(title: "Today")
                            TranscriberListRow(icon: .symbol("waveform"), title: "Weekly standup", accessories: [.tag("Recorded", .neutral)], isSelected: true, onSelect: {}, onActivate: {})
                        }
                        .padding(.horizontal, rem(TranscriberPageGrid.listPlateInset))
                    })
                    .frame(height: rem(180))
                )
            },
            gallery("notes-toolbar", "Floating notes toolbar: the one-row bar at rest, and with an active mark", width: 820) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(12)) {
                    TranscriberNotesToolbar(model: NotesToolbarModel(), onCommand: { _ in })
                    TranscriberNotesToolbar(model: NotesToolbarModel(activeMarks: [.bold], isCompact: true), onCommand: { _ in })
                })
            },
            gallery("selection-bubble", "Selection bubble: block type, active mark, Ask and the four writing skills", width: 520) { _ in
                AnyView(TranscriberSelectionBubble(model: SelectionBubbleModel(blockType: .todo, activeMarks: [.bold], isVisible: true),
                                              onBlockType: {}, onMark: { _ in }, onAsk: {}, onSkill: { _ in }))
            },
            gallery("block-handle", "Block handle: rest, active, the quiet form beside the block with the caret, the grip alone under 44 points of margin, and the grip dots alone as a widget tile draws them", width: 320) { _ in
                AnyView(HStack(spacing: rem(24)) {
                    TranscriberBlockHandle(blockName: "Summary", isVisible: true, isActive: false, onInsert: {}, onActions: {})
                    TranscriberBlockHandle(blockName: "Draft release note", isVisible: true, isActive: true, onInsert: {}, onActions: {})
                    TranscriberBlockHandle(blockName: "Decision", showsInsert: false, onInsert: {}, onActions: {})
                    TranscriberBlockHandle(blockName: "Open question", isQuiet: true, onInsert: {}, onActions: {})
                    TranscriberGripDots().foregroundStyle(TranscriberTheme.textSecondary)
                }.background(TranscriberTheme.backgroundBase))
            },
            gallery("page-actions", "Page actions: a titled All meetings row with its tinted Ask button and the meeting tab row, whose Copy and Ask live once in the page header bar", width: 840) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(12)) {
                    TranscriberPageActions(title: "All meetings", actions: [
                        TranscriberPageAction(id: "new-folder", title: "New folder", symbol: "folder.badge.plus"),
                        TranscriberPageAction(id: "move", title: "Move", symbol: "folder"),
                        TranscriberPageAction(id: "copy", title: "Copy notes", symbol: "doc.on.doc"),
                        TranscriberPageAction(id: "export", title: "Export", symbol: "square.and.arrow.up"),
                        TranscriberPageAction(id: "ask", title: "Ask", symbol: "bubble.left.and.bubble.right", emphasis: .tinted),
                    ]).frame(width: rem(792))
                    TranscriberPageActions(actions: [
                        TranscriberPageAction(id: "template", title: "Template", symbol: "rectangle.split.3x1", showsChevron: true),
                        TranscriberPageAction(id: "regenerate", title: "Regenerate summary", symbol: "arrow.clockwise"),
                        TranscriberPageAction(id: "export", title: "Export", symbol: "square.and.arrow.up"),
                    ]).frame(width: rem(760))
                })
            },
            gallery("call-notice", "Call notice specimens: the countdown at 10 seconds and in its amber final second, the advisory signal-lost notice and the post-stop Undo notice with its remaining time, each as one row", width: 900, actualSize: true) { _ in
                AnyView(VStack(alignment: .leading, spacing: 16) {
                    row("countdown 10 s") { TranscriberCallNotice(model: TranscriberCallNoticeLogic.countdownModel(remainingSeconds: 10, totalSeconds: 10, showsClose: false)) }
                    row("countdown final") { TranscriberCallNotice(model: TranscriberCallNoticeLogic.countdownModel(remainingSeconds: 1, totalSeconds: 10, showsClose: false)) }
                    row("advisory") { TranscriberCallNotice(model: TranscriberCallNoticeLogic.advisoryModel()) }
                    row("undo") { TranscriberCallNotice(model: TranscriberCallNoticeLogic.undoModel(remainingSeconds: 14)) }
                })
            },
            gallery("capture-mode-switch", "Capture mode switch: the compact icon style at regular and mini size, the named style with Live meeting and In person, and the no-link variant with In person alone", width: 640) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(14)) {
                    row("icon compact") { MeetingCaptureModeSwitch(mode: .call, style: .icon, onSelect: { _ in }) }
                    row("icon mini") { MeetingCaptureModeSwitch(mode: .inPerson, size: .mini, style: .icon, onSelect: { _ in }) }
                    row("named") { MeetingCaptureModeSwitch(mode: .call, style: .named, onSelect: { _ in }) }
                    row("named in person") { MeetingCaptureModeSwitch(mode: .inPerson, style: .named, onSelect: { _ in }) }
                    row("no link") { MeetingCaptureModeSwitch(mode: .inPerson, style: .named, modes: [.inPerson], onSelect: { _ in }) }
                })
            },
            gallery("meeting-now-overlay", "Meeting now overlay at the 472 point card inside a 520 by 600 surface: the single status line, the 24 point title, Google Meet, the attendee stack and names, the Capture block with the named switch and its source explanation above Join & transcribe, Snooze 1 min and Dismiss", width: 560) { _ in
                let now = Date(timeIntervalSince1970: 1_800_000_000)
                let attendees = ["Avery Quinn", "Jordan Vale", "Sam Ortega"].compactMap {
                    CalendarAttendee(identifier: "gallery-\($0)", displayName: $0, emailAddress: nil)
                }
                let event = UnifiedCalendarEvent(
                    id: "gallery-meeting-now", title: "Quillet design review",
                    startDate: now.addingTimeInterval(42), endDate: now.addingTimeInterval(1_842),
                    isAllDay: false, source: .eventKit,
                    meetingURL: URL(string: "https://meet.google.com/abc-defg-hij"),
                    attendees: attendees
                )
                let candidate = MeetingNowCandidate(
                    event: event, phase: .before, occurrenceKey: "gallery",
                    peopleLine: "Avery Quinn, Jordan Vale, Sam Ortega",
                    timeLabel: "Starts in 42 sec", otherMeetingCount: 0
                )
                return AnyView(
                    MeetingNowOverlay(
                        candidate: candidate, defaultAction: .joinAndRecord, captureMode: .call,
                        onAction: { _ in }, onSelectCaptureMode: { _ in }, onDismiss: {}, onSnooze: {}
                    )
                    .environment(\.meetingNowFrozenNow, now)
                    .frame(width: rem(520), height: rem(600))
                )
            },
            gallery("bluetooth-audio-panel", "Bluetooth audio panel in its five states at the 436 point preview card: Devices with the Output check, Use as output and Connect, Loading with the reserved list height, Connecting with Cancel beside the pending speaker and the check unmoved, Error with Speaker unavailable and Retry beside the failed row, and Empty with Open Bluetooth settings, each over the footnote", width: 660) { _ in
                let rows = [
                    TranscriberBluetoothAudioRow(id: "g1", name: "Studio headphones", symbol: "headphones", connected: true, isOutput: true),
                    TranscriberBluetoothAudioRow(id: "g2", name: "Desk earbuds", symbol: "headphones", connected: true, isOutput: false),
                    TranscriberBluetoothAudioRow(id: "g3", name: "Kitchen speaker", symbol: "hifispeaker.fill", connected: false, isOutput: false),
                ]
                func card(_ panel: TranscriberBluetoothAudioPanel) -> some View {
                    panel
                        .padding(TranscriberBluetoothAudioMetrics.inset)
                        .frame(width: rem(436))
                        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerLarge))
                        .overlay {
                            RoundedRectangle(cornerRadius: TranscriberTheme.cornerLarge)
                                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
                        }
                }
                return AnyView(VStack(alignment: .leading, spacing: rem(20)) {
                    row("devices") { card(TranscriberBluetoothAudioPanel(rows: rows)) }
                    row("loading") { card(TranscriberBluetoothAudioPanel(rows: [], hasRead: false)) }
                    row("connecting") { card(TranscriberBluetoothAudioPanel(rows: rows, pendingID: "g3")) }
                    row("error") {
                        card(TranscriberBluetoothAudioPanel(rows: rows, problem: "Speaker unavailable. Check its power and range."))
                    }
                    row("empty") { card(TranscriberBluetoothAudioPanel(rows: [])) }
                    row("footnote") {
                        Text(TranscriberBluetoothAudioLogic.footnote)
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                })
            },
            gallery("recording-island", "Recording island while a meeting records: the floating capsule clear of the screen edge on a display without a camera housing with close, the Meeting label, nine live waveform bars, pause and red stop on one even gap, the same capsule paused with the bars held as a flat line and Paused and the standing recorded time as the label, the island beside a camera housing with the black camera gap between the left wing and pause and stop, and both islands widened to the left by a notice that reads in full, which names the meeting on a second line beside the housing, every row at the x its geometry gives it on one shared screen space so a notice widens the island to the left and pause and stop keep their x", width: 1120, actualSize: true) { _ in
                let icon = MenuBarIconRenderer.make(choice: AppConfig().menuBarIcon)
                    ?? TranscriberGlyphImage.image(.waveform, size: 18, badge: .microphone)
                icon.isTemplate = true
                let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
                let bar = NotchIndicatorGeometry.presentation(
                    screen: screen, visibleFrame: CGRect(x: 0, y: 0, width: 1512, height: 954),
                    topInset: 0, left: nil, right: nil)
                let floating = bar.recordingIsland(in: screen)
                let notch = NotchIndicatorGeometry(cutout: CGRect(x: 666, y: 950, width: 180, height: 32), wingWidth: 110)
                let housing = notch.recordingIsland(in: screen)
                // A notice the app sends when a dictation could not be pasted during a meeting.
                let notice = "Dictation wasn't pasted. Find it in Dictations."
                let levels: [CGFloat] = [0.25, 0.45, 0.7, 0.9, 1, 0.8, 0.55, 0.35, 0.2]
                func island(_ geometry: NotchIndicatorGeometry, paused: Bool, notice: String? = nil) -> some View {
                    RecordingIslandView(geometry: geometry, title: notice ?? (paused ? "Paused" : "Meeting"),
                                        meetingStatus: notice == nil ? nil : "Meeting recording",
                                        icon: icon, accent: NSColor(TranscriberTheme.recording), paused: paused,
                                        power: { -30 }, frozenLevels: levels,
                                        recordedTime: { paused ? MeetingRecordedTime(startedAt: SampleLibrary.base) : nil },
                                        frozenNow: SampleLibrary.base.addingTimeInterval(252),
                                        onCancel: {}, onOpenHome: {},
                                        onTogglePause: {}, onStop: {})
                }
                let entries: [(label: String, geometry: NotchIndicatorGeometry, paused: Bool, notice: String?)] = [
                    ("recording", floating, false, nil),
                    ("paused", bar.recordingIsland(in: screen, pause: (word: "Paused", clock: "04:12")), true, nil),
                    ("beside housing", housing, false, nil),
                    ("notice", bar.recordingIsland(in: screen, notice: notice, status: "Meeting recording"), false, notice),
                    ("notice, housing", notch.recordingIsland(in: screen, notice: notice, status: "Meeting recording"), false, notice),
                ]
                // One shared screen coordinate space: every row places its island at the x its
                // geometry gives it on the screen, so a notice widens the island to the left and
                // pause and stop keep the same x in every row.
                let spaceWidth = entries.map { $0.geometry.frame().maxX }.max() ?? screen.width
                return AnyView(VStack(alignment: .leading, spacing: 20) {
                    ForEach(entries.indices, id: \.self) { index in
                        let entry = entries[index]
                        row(entry.label) {
                            HStack(spacing: 0) {
                                Color.clear.frame(width: entry.geometry.frame().minX)
                                island(entry.geometry, paused: entry.paused, notice: entry.notice)
                                Spacer(minLength: 0)
                            }
                            .frame(width: spaceWidth, alignment: .leading)
                        }
                    }
                })
            },
            gallery("notch-instruction", "Notch instruction panels: the working state with the textSecondary spinner, latest operation summary and pinned Cancel, and the review state at the instruction width leading with Review needed, its reason and Review in app as the sole primary action", width: 700, actualSize: true) { _ in
                AnyView(VStack(alignment: .leading, spacing: 16) {
                    row("working") {
                        let request = "Rewrite this paragraph in a friendlier tone"
                        let results = [NotchToolResult(ComputerUseTraceEvent(kind: "tool_result", title: "Tool result", body: "Replaced the paragraph", compactSummary: "Replaced the paragraph", status: "executed"))].compactMap { $0 }
                        NotchLiveInstructionView(
                            instruction: request,
                            status: "Working", appName: "Notes", appIcon: nil, accent: TranscriberTheme.accent,
                            toolResults: results,
                            onCollapse: {}, onCancel: {}
                        )
                        // What the notch gives work: 440 wide and as high as its text and results.
                        .frame(width: 440, height: NotchInstructionLayout.workingHeight(instruction: request, toolResults: results, width: 440))
                    }
                    row("review") {
                        let request = "Rewrite this paragraph in a friendlier tone"
                        let reason = "The paragraph changed while the edit was running."
                        NotchLiveInstructionView(
                            instruction: request,
                            status: reason, appName: "Notes", appIcon: nil, accent: TranscriberTheme.accent,
                            requiresReview: true, outcome: .success, onReview: {}, onCollapse: {}, onCancel: {}
                        )
                        .frame(width: NotchInstructionMetrics.instructionWidth,
                               height: NotchInstructionLayout.reviewHeight(instruction: request, status: reason,
                                                                           width: NotchInstructionMetrics.instructionWidth))
                    }
                })
            },
            gallery("quill-answer-panel", "Quill answer panel: the question, a content-fitted answer, Copy with inline Copied feedback, the labelled New conversation control and the bordered Follow up capsule", width: 500, actualSize: true) { _ in
                let answer = "The beta ships on Friday to the design partners, and the old export path stays until the migration finishes."
                let question = "What did we decide about the beta?"
                let natural = QuillAssistantLayout.contentHeight(answer: answer, question: question, width: 368)
                let panelHeight = QuillAssistantLayout.height(contentHeight: natural)
                return AnyView(
                    QuillAssistantView(answer: answer, question: question,
                                      contentHeight: max(1, panelHeight - QuillAssistantLayout.chromeHeight),
                                      onFollowUp: {}, onDismiss: {})
                        .frame(width: 368)
                )
            },
            gallery("recording-indicator-style-picker", "Recording indicator style picker: the Recording indicator title, the shared Style, At rest and Recording headers and three full-width radio rows with dark preview fields and Classic selected", width: 592) { _ in
                AnyView(RecordingIndicatorStylePicker(selection: .classic, onSelect: { _ in }))
            },
            gallery("model-uses", "Model use list for one shared download: an active feature and two downloaded features, and a not downloaded use", width: 520) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("shared uses") {
                        TranscriberModelUseList(uses: [
                            .init(id: "quill", title: "Quill", symbol: "pencil.line", state: .active),
                            .init(id: "dictation", title: "Dictation", symbol: "mic", state: .downloaded),
                            .init(id: "cleanup", title: "Cleanup", symbol: "sparkles", state: .downloaded),
                        ])
                    }
                    row("not downloaded") {
                        TranscriberModelUseList(uses: [
                            .init(id: "dictation", title: "Dictation", symbol: "mic", state: .notDownloaded),
                        ])
                    }
                })
            },
            gallery("phosphor-icon", "Phosphor icon atom: the Bold, Fill and Regular weights, the four sizes, composed badges and badged glyphs") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("weights") {
                        HStack(spacing: rem(20)) {
                            TranscriberPhosphorIcon(.bell, size: rem(28), weight: .bold)
                            TranscriberPhosphorIcon(.bell, size: rem(28), weight: .fill)
                            TranscriberPhosphorIcon(.bell, size: rem(28), weight: .regular)
                        }
                    }
                    row("sizes") {
                        HStack(spacing: rem(14)) {
                            TranscriberPhosphorIcon(.bell, size: rem(14))
                            TranscriberPhosphorIcon(.bell, size: rem(16))
                            TranscriberPhosphorIcon(.bell, size: rem(20))
                            TranscriberPhosphorIcon(.bell, size: rem(32))
                        }
                    }
                    row("badges") {
                        HStack(spacing: rem(16)) {
                            TranscriberPhosphorIcon(.bell, size: rem(28), badge: .plus)
                            TranscriberPhosphorIcon(.bell, size: rem(28), badge: .warning)
                            TranscriberPhosphorIcon(.bell, size: rem(28), badge: .check)
                            TranscriberPhosphorIcon(.bell, size: rem(28), badge: .gear)
                        }
                    }
                })
            },
            gallery("shimmer", "Shimmer atom: a readable status label carrying its highlight sweep, and the block placeholder for skeletons") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("status") { TranscriberShimmer("Saving question").font(TranscriberTheme.callout()) }
                    row("long status") { TranscriberShimmer("Transcribing the microphone and system audio").font(TranscriberTheme.callout()) }
                    row("block") { TranscriberShimmerBlock().frame(width: rem(280), height: rem(40)) }
                })
            },
            gallery("disclosure", "Disclosure molecule: a collapsed disclosure and an expanded one with its content, both with a leading glyph") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("collapsed") {
                        TranscriberDisclosure(title: "Sources", icon: .bookOpen, metric: { rem($0) }) { Text("Hidden until expanded") }
                    }
                    row("expanded") {
                        TranscriberDisclosure(title: "Sources", icon: .bookOpen, initiallyExpanded: true, metric: { rem($0) }) {
                            Text("Meeting notes, 12 March, passage 3")
                        }
                    }
                }.font(TranscriberTheme.callout()).chatTheme(TranscriberTheme.metrics.chatElements))
            },
            gallery("activity-row", "Activity row molecule: pending, running, completed and failed states, with and without a detail line") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("pending") { TranscriberActivityRow(title: "Indexing notes", state: .pending) }
                    row("running") { TranscriberActivityRow(title: "Summarizing", detail: "Meeting notes, 4,212 words", state: .running) }
                    row("completed") { TranscriberActivityRow(title: "Summarizing", detail: "Meeting notes, 4,212 words", state: .completed) }
                    row("failed") { TranscriberActivityRow(title: "Summarizing", detail: "The model download stopped", state: .failed) }
                }.chatTheme(TranscriberTheme.metrics.chatElements))
            },
            gallery("reasoning", "Reasoning molecule: a streaming summary with its shimmer label, a completed summary with elapsed time, and an expanded summary") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("streaming") { TranscriberReasoning(summary: "Comparing the transcript with the notes", state: .streaming) }
                    row("completed") { TranscriberReasoning(summary: "Comparing the transcript with the notes", state: .completed, elapsedSeconds: 94) }
                    row("expanded") {
                        TranscriberReasoning(summary: "The answer draws on the approved notes and cites passage 3.", state: .completed, elapsedSeconds: 94, initiallyExpanded: true)
                    }
                }.chatTheme(TranscriberTheme.metrics.chatElements))
            },
            gallery("source-passage", "Source passage molecule: a numbered passage with metadata, a preview and its open action, short and wrapping previews") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("passage") {
                        TranscriberSourcePassage(number: 3, metadata: "Meeting notes, 12 March, 14:02", preview: "The launch review settled the onboarding copy.") {}
                    }
                    row("wrapping preview") {
                        TranscriberSourcePassage(number: 12, metadata: "Granola import, 9 March", preview: "A longer preview that wraps past three lines inside the passage row and then truncates at the line limit the component sets, so the reader sees the ellipsis that marks the rest of the passage waiting behind the row. The sentence keeps going with enough words to fill every line the limit allows, at the hundred percent step and at the hundred and fifty percent step of the picture pair alike, because the gallery grows with the zoom and the line limit stays three.") {}
                    }
                }.chatTheme(TranscriberTheme.metrics.chatElements))
            },
            gallery("message", "Message molecule: the user bubble on its raised surface and the flat assistant content") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("user") {
                        TranscriberMessage(role: .user) { Text("Summarize the launch review").font(TranscriberTheme.body()) }
                    }
                    row("assistant") {
                        TranscriberMessage(role: .assistant) { Text("The launch review settled the onboarding copy and the empty state wording.").font(TranscriberTheme.body()) }
                    }
                }.chatTheme(TranscriberTheme.metrics.chatElements))
            },
            gallery("attachment", "Attachment molecule: a removable context chip with a file glyph and a notes glyph") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("file") { TranscriberAttachment(title: "launch-review.md", icon: .fileText) {} }
                    row("notes") { TranscriberAttachment(title: "Meeting notes", icon: .bookOpen) {} }
                }.chatTheme(TranscriberTheme.metrics.chatElements))
            },
            gallery("attachment-preview", "Attachment preview molecule: the glyph fallback tile, and the compact row with the preview turned off") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("glyph fallback") {
                        TranscriberAttachmentPreview(title: "launch-review.pdf", detail: "PDF, 2.4 MB", icon: .fileText, onRemove: {})
                    }
                    row("no preview") {
                        TranscriberAttachmentPreview(title: "launch-review.pdf", detail: "PDF, 2.4 MB", showsPreview: false, onRemove: {})
                    }
                }.chatTheme(TranscriberTheme.metrics.chatElements))
            },
            gallery("tool", "Tool molecule: a running tool card, a completed card expanded with input and output, and a failed card with its error") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("running") { TranscriberTool(title: "Search meetings", state: .running) }
                    row("completed") {
                        TranscriberTool(title: "Search meetings", state: .completed, input: "query: launch review", output: "3 passages", initiallyExpanded: true)
                    }
                    row("failed") {
                        TranscriberTool(title: "Search meetings", state: .failed, error: "The index is still building", initiallyExpanded: true)
                    }
                }.chatTheme(TranscriberTheme.metrics.chatElements))
            },
            gallery("markdown-box", "Markdown box organism: a code block on the raised surface, and wide content that scrolls sideways under the edge fade") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("code") {
                        TranscriberMarkdownBox(surface: TranscriberTheme.backgroundRaised, edge: TranscriberTheme.surfaceBorder, edgeWidth: 0.5, cornerRadius: rem(8), fadeWidth: rem(24), fillsWidth: true) {
                            Text(verbatim: "let answer = parse(markdown)\nrender(answer)").font(.system(size: rem(12), design: .monospaced)).padding(rem(12))
                        }
                    }
                    row("wide content") {
                        TranscriberMarkdownBox(surface: TranscriberTheme.backgroundRaised, edge: TranscriberTheme.surfaceBorder, edgeWidth: 0.5, cornerRadius: rem(8), fadeWidth: rem(24), fillsWidth: false) {
                            Text(verbatim: "A wide cell that overflows the pane and scrolls sideways under the fade").font(TranscriberTheme.reading()).padding(rem(12))
                        }.frame(width: rem(280))
                    }
                })
            },
            gallery("markdown-response", "Markdown response organism: a rendered answer with a heading, a paragraph, a task list, a quote, a rule, a code block and a table") { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(10)) {
                    row("answer") {
                        TranscriberMarkdownResponse(SampleLibrary.fullMarkdownNotes)
                            .font(TranscriberTheme.reading())
                    }
                }.chatTheme(TranscriberTheme.metrics.chatElements))
            },
        ]
    }
}

/// The Actions board composition: the Transcript and All meetings cards drawn from the shared
/// page action row, action bar, avatars, time links and segmented control.
private struct ActionsBoardPreview: View {
    var body: some View {
        VStack(spacing: rem(16)) {
            transcriptCard
            meetingsCard
        }
        .padding(rem(24))
        .frame(width: rem(840), height: rem(540), alignment: .top)
        .background(TranscriberTheme.backgroundBase)
    }

    private var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: rem(12))
    }

    private var transcriptCard: some View {
        VStack(spacing: 0) {
            TranscriberActionBar(title: "Transcript", hintLabel: "Copy transcript", hintShortcut: MeetingDetailShortcuts.copy,
                            onHint: {}, hintInk: TranscriberTheme.textPrimary, onAsk: {}, onActions: {},
                            placement: .header, barHeight: NotesEditorMetrics.actionFooterHeight)
            HStack {
                Text("Transcript").font(TranscriberTheme.font(size: 15, weight: .semibold)).foregroundStyle(TranscriberTheme.textPrimary)
                Spacer()
                TranscriberPageActions(actions: [
                    TranscriberPageAction(id: "add-to-notes", title: "Add to notes", symbol: "plus"),
                    TranscriberPageAction(id: "export", title: "Export", symbol: "square.and.arrow.up"),
                ])
            }
            .padding(.leading, rem(12)).frame(height: rem(48))
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: rem(1))
            HStack(spacing: rem(8)) {
                TranscriberIcon(.magnifyingGlass, size: rem(14)).foregroundStyle(TranscriberTheme.textTertiary)
                Text("Find in transcript").font(TranscriberTheme.font(size: 13)).foregroundStyle(TranscriberTheme.textSecondary)
                Spacer()
                HStack(spacing: rem(4)) {
                    Text("All speakers").font(TranscriberTheme.font(size: 12, weight: .medium))
                    TranscriberIcon(.caretDown, size: rem(10))
                }
                .foregroundStyle(TranscriberTheme.textSecondary)
                .padding(.horizontal, rem(10)).frame(height: rem(28))
                .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: rem(6)))
                HStack(spacing: rem(4)) {
                    TranscriberIcon(.waveform, size: rem(12))
                    Text("Follow playback").font(TranscriberTheme.font(size: 12, weight: .medium))
                }
                .foregroundStyle(TranscriberTheme.textSecondary)
                .padding(.leading, rem(16))
            }
            .padding(.horizontal, rem(12)).frame(height: rem(44))
            VStack(spacing: rem(6)) {
                transcriptRow(time: "08:24", initials: "JV", name: "Jordan Vale",
                             text: "Let’s keep the old exporter available until the migration is done.", selected: true)
                transcriptRow(time: "08:41", initials: "AQ", name: "Avery Quinn",
                             text: "Okay. I’ll put both paths in the release note, with a sample file.", selected: false)
            }
            .padding(.horizontal, rem(12)).padding(.vertical, rem(4))
            Spacer(minLength: 0)
        }
        .frame(width: rem(792), height: rem(240))
        .background(TranscriberTheme.backgroundRaised, in: cardShape)
        .overlay { cardShape.strokeBorder(TranscriberTheme.listBorder, lineWidth: rem(1)) }
        .clipShape(cardShape)
    }

    private func transcriptRow(time: String, initials: String, name: String, text: String, selected: Bool) -> some View {
        HStack(spacing: rem(10)) {
            HStack(spacing: rem(4)) {
                TranscriberIcon(.play, size: rem(10), weight: .state)
                Text(time).font(TranscriberTheme.font(size: 12, weight: .medium)).monospacedDigit()
            }
            .foregroundStyle(TranscriberTheme.textSecondary)
            .padding(.horizontal, rem(6)).frame(height: rem(22))
            .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: rem(6)))
            TranscriberAvatar(name: name, size: 24, fontSize: 9)
            Text(name).font(TranscriberTheme.font(size: 12, weight: .medium)).foregroundStyle(TranscriberTheme.textPrimary)
                .frame(width: rem(92), alignment: .leading)
            Text(text).font(TranscriberTheme.font(size: 14)).foregroundStyle(TranscriberTheme.textPrimary).lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, rem(10)).frame(height: rem(42))
        .background(selected ? TranscriberTheme.surfaceSelected : Color.clear, in: RoundedRectangle(cornerRadius: rem(6)))
    }

    private var meetingsCard: some View {
        VStack(spacing: 0) {
            TranscriberActionBar(title: "All meetings", primaryLabel: "Open meeting", onPrimary: {}, onAsk: {}, onActions: {},
                            placement: .header, barHeight: NotesEditorMetrics.actionFooterHeight)
            HStack {
                Text("All meetings").font(TranscriberTheme.font(size: 15, weight: .semibold)).foregroundStyle(TranscriberTheme.textPrimary)
                Spacer()
                TranscriberPageActions(actions: [
                    TranscriberPageAction(id: "new-folder", title: "New folder", symbol: "folder.badge.plus"),
                    TranscriberPageAction(id: "move", title: "Move", symbol: "folder"),
                    TranscriberPageAction(id: "copy", title: "Copy notes", symbol: "doc.on.doc"),
                    TranscriberPageAction(id: "export", title: "Export", symbol: "square.and.arrow.up"),
                    TranscriberPageAction(id: "ask", title: "Ask", symbol: "bubble.left.and.bubble.right", emphasis: .tinted),
                ])
            }
            .padding(.leading, rem(12)).frame(height: rem(48))
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: rem(1))
            HStack(spacing: rem(8)) {
                TranscriberIcon(.magnifyingGlass, size: rem(14)).foregroundStyle(TranscriberTheme.textTertiary)
                Text("Search meetings and folders…").font(TranscriberTheme.font(size: 13)).foregroundStyle(TranscriberTheme.textSecondary)
                Spacer()
                HStack(spacing: rem(4)) {
                    Text("Last meeting").font(TranscriberTheme.font(size: 12, weight: .medium))
                    TranscriberIcon(.caretDown, size: rem(10))
                }
                .foregroundStyle(TranscriberTheme.textSecondary)
                .padding(.horizontal, rem(10)).frame(height: rem(28))
                .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: rem(6)))
                TranscriberSegmentedControl(options: ["Grid", "List", "Panel"], selection: .constant("List"),
                                       accessibilityLabel: "View", selectedKind: .tinted, size: .compact,
                                       title: { _ in "" },
                                       symbol: { $0 == "Grid" ? "square.grid.2x2" : ($0 == "List" ? "list.bullet" : "sidebar.right") },
                                       accessibilityTitle: { $0 })
                    .fixedSize()
            }
            .padding(.horizontal, rem(12)).frame(height: rem(44))
            VStack(spacing: 0) {
                meetingRow(title: "Quillet beta review", folder: "Product launch", time: "10:23", duration: "32m", selected: true)
                meetingRow(title: "Launch readiness check", folder: "Product launch", time: "09:30", duration: "24m", selected: false)
            }
            .padding(.horizontal, rem(12)).padding(.vertical, rem(8))
            Spacer(minLength: 0)
        }
        .frame(width: rem(792), height: rem(224))
        .background(TranscriberTheme.backgroundRaised, in: cardShape)
        .overlay { cardShape.strokeBorder(TranscriberTheme.listBorder, lineWidth: rem(1)) }
        .clipShape(cardShape)
    }

    private func meetingRow(title: String, folder: String, time: String, duration: String, selected: Bool) -> some View {
        HStack(spacing: rem(10)) {
            TranscriberIcon(.waveform, size: rem(14)).foregroundStyle(TranscriberTheme.textSecondary)
            Text(title).font(TranscriberTheme.font(size: 14)).foregroundStyle(TranscriberTheme.textPrimary)
            Spacer(minLength: 0)
            HStack(spacing: rem(4)) {
                TranscriberIcon(.folderSimple, size: rem(12)).foregroundStyle(TranscriberTheme.textSecondary)
                Text(folder).font(TranscriberTheme.font(size: 12)).foregroundStyle(TranscriberTheme.textSecondary)
            }
            .frame(width: rem(118), alignment: .leading)
            HStack(spacing: rem(-4)) {
                TranscriberAvatar(name: "Avery Quinn", size: 20, fontSize: 8)
                TranscriberAvatar(name: "Jordan Vale", size: 20, fontSize: 8)
                TranscriberAvatar(name: "Riley Park", size: 20, fontSize: 8)
                Text("+1").font(TranscriberTheme.font(size: 9, weight: .medium)).foregroundStyle(TranscriberTheme.textSecondary)
                    .frame(width: rem(20), height: rem(20)).background(TranscriberTheme.listIron, in: Circle())
            }
            .frame(width: rem(86), alignment: .leading)
            Text(time).font(TranscriberTheme.font(size: 12)).monospacedDigit().foregroundStyle(TranscriberTheme.textSecondary)
                .frame(width: rem(44), alignment: .trailing)
            Text(duration).font(TranscriberTheme.font(size: 12)).monospacedDigit().foregroundStyle(TranscriberTheme.textTertiary)
                .frame(width: rem(30), alignment: .trailing)
        }
        .padding(.horizontal, rem(10)).frame(height: rem(42))
        .background(selected ? TranscriberTheme.surfaceSelected : Color.clear, in: RoundedRectangle(cornerRadius: rem(6)))
    }
}

/// The fixed aggregate snapshots the Insights renders draw.
enum InsightsBoardFixture {
    /// One badge per track that agrees with the snapshot's own All time figures. A library with
    /// meetings unlocked its tiers over three dates and has two tracks still locked, so the
    /// gallery shows both tile states. A first dictation has unlocked nothing.
    static func achievements(_ snapshot: InsightsSnapshot) -> [Achievement] {
        let lifetime = snapshot.lifetime
        var ledger = AchievementLedger()
        var totals: [AchievementTrack: Int] = [
            .words: lifetime.dictationWords, .meetings: lifetime.meetings,
            .hours: Int(lifetime.meetingDurationSeconds / 3_600), .streak: snapshot.longestStreakDays,
        ]
        if lifetime.meetings > 0 {
            _ = ledger.update([.words: 12_000, .meetings: 30, .hours: 8], now: now.addingTimeInterval(-86_400 * 61))
            _ = ledger.update([.words: 41_000, .meetings: 52, .hours: 22, .notes: 14, .streak: 8],
                              now: now.addingTimeInterval(-86_400 * 40))
            totals.merge([.notes: 18, .terms: 6]) { $1 }
        }
        // A quiet period had no activity to unlock anything, so its last tiers predate it.
        let isQuiet = !InsightsPageLogic.hasActivity(snapshot.selected)
        return ledger.update(totals, now: now.addingTimeInterval(-86_400 * (isQuiet ? 35 : 9))).badges
    }

    static var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = .current
        return value
    }

    static var now: Date {
        let parts = DateComponents(year: 2026, month: 12, day: 19, hour: 12)
        return calendar.date(from: parts) ?? Date(timeIntervalSince1970: 1_798_761_600)
    }

    private static let barValues = [435, 180, 0, 620, 930, 710, 380, 565, 0, 0, 805, 1040, 480, 630, 395, 145, 0, 745, 925, 1320, 840, 500, 0, 0, 650, 1030, 720, 950, 485, 275]

    /// Meetings per day for the wide board, 24 in all, and the transcribed words they held.
    private static let meetingValues = [1, 0, 1, 1, 2, 1, 0, 1, 0, 0, 2, 1, 1, 0, 1, 1, 0, 1, 2, 1, 1, 0, 0, 0, 1, 2, 1, 1, 0, 1]
    private static let meetingWordValues = [1800, 0, 4100, 2100, 4300, 1500, 0, 2400, 0, 0, 3900, 1700, 2200, 0, 1600,
                                            1900, 0, 2300, 4100, 2000, 1400, 0, 0, 0, 1800, 3600, 1600, 2100, 0, 1960]

    private static func activity(_ values: [Int], withMeetings: Bool = false) -> [InsightsDailyActivity] {
        let start = calendar.startOfDay(for: calendar.date(from: DateComponents(year: 2026, month: 11, day: 20)) ?? now)
        return values.enumerated().map { index, value in
            let date = calendar.date(byAdding: .day, value: index, to: start) ?? start
            let meetings = withMeetings && meetingValues.indices.contains(index) ? meetingValues[index] : 0
            let meetingWords = withMeetings && meetingWordValues.indices.contains(index) ? meetingWordValues[index] : 0
            let pace = value > 0 ? 138 + Double((index * 7) % 23 - 11) : 0
            return InsightsDailyActivity(date: date, words: value + meetingWords, meetings: meetings, meetingWords: meetingWords, averageWPM: pace)
        }
    }

    static let wide: InsightsSnapshot = {
        let selected = InsightsTotals(dictationWords: 15755, dictationSessions: 184, meetingWords: 48360,
                                      meetings: 24, averageWPM: 138, meetingDurationSeconds: 45600)
        let lifetime = InsightsTotals(dictationWords: 58412, dictationSessions: 642, meetingWords: 174620,
                                      meetings: 86, averageWPM: 131, meetingDurationSeconds: 200000)
        return InsightsSnapshot(
            range: .thirtyDays, generatedAt: now, lifetime: lifetime, selected: selected,
            dailyActivity: activity(barValues, withMeetings: true), currentStreakDays: 6, longestStreakDays: 12, activeDaysInRange: 24,
            dictationWords: [
                InsightsWordFrequency(word: "review", count: 42), InsightsWordFrequency(word: "launch", count: 36),
                InsightsWordFrequency(word: "Quillet", count: 28), InsightsWordFrequency(word: "brief", count: 24),
                InsightsWordFrequency(word: "notes", count: 21),
            ],
            meetingWords: [
                InsightsWordFrequency(word: "design", count: 96), InsightsWordFrequency(word: "release", count: 83),
                InsightsWordFrequency(word: "testing", count: 67), InsightsWordFrequency(word: "Halvik", count: 48),
                InsightsWordFrequency(word: "roadmap", count: 39),
            ],
            appUsage: [
                InsightsUsage(id: "bundle:com.apple.Notes", name: "Notes", sessions: 74, words: 10738),
                InsightsUsage(id: "bundle:com.apple.mail", name: "Mail", sessions: 46, words: 5000),
                InsightsUsage(id: "bundle:com.tinyspeck.slackmacgap", name: "Slack", sessions: 32, words: 3100),
                InsightsUsage(id: "bundle:com.apple.Safari", name: "Safari", sessions: 21, words: 2100),
                InsightsUsage(id: "bundle:com.apple.iCal", name: "Calendar", sessions: 7, words: 700),
                InsightsUsage(id: "bundle:com.apple.MobileSMS", name: "Messages", sessions: 4, words: 400),
            ],
            meetingTypeUsage: [
                InsightsUsage(id: "type:standup", name: "Standup", sessions: 9, words: 5000),
                InsightsUsage(id: "type:design review", name: "Design review", sessions: 6, words: 4000),
                InsightsUsage(id: "type:one-on-one", name: "One-on-one", sessions: 4, words: 2500),
                InsightsUsage(id: "type:planning", name: "Planning", sessions: 3, words: 1800),
                InsightsUsage(id: "type:workshop", name: "Workshop", sessions: 2, words: 1100),
            ]
        )
    }()

    static func inactive(history: Bool) -> InsightsSnapshot {
        let empty = InsightsTotals(dictationWords: 0, dictationSessions: 0, meetingWords: 0, meetings: 0,
                                   averageWPM: 0, meetingDurationSeconds: 0)
        return InsightsSnapshot(range: .thirtyDays, generatedAt: now, lifetime: history ? wide.lifetime : empty,
                                selected: empty, dailyActivity: [], currentStreakDays: 0, longestStreakDays: history ? wide.longestStreakDays : 0,
                                activeDaysInRange: 0, dictationWords: [], meetingWords: [], appUsage: [], meetingTypeUsage: [])
    }

    static let firstDictation: InsightsSnapshot = {
        var values = [Int](repeating: 0, count: 30)
        values[29] = 24
        let totals = InsightsTotals(dictationWords: 24, dictationSessions: 1, meetingWords: 0,
                                    meetings: 0, averageWPM: 96, meetingDurationSeconds: 0)
        let first = InsightsFirstDictation(destinationName: "Notes", day: calendar.startOfDay(for: now), words: 24)
        return InsightsSnapshot(
            range: .thirtyDays, generatedAt: now, lifetime: totals, selected: totals,
            dailyActivity: activity(values), currentStreakDays: 1, longestStreakDays: 1, activeDaysInRange: 1,
            dictationWords: [InsightsWordFrequency(word: "today", count: 1)], meetingWords: [],
            appUsage: [InsightsUsage(id: "bundle:com.apple.Notes", name: "Notes", sessions: 1, words: 24)],
            meetingTypeUsage: [], firstDictation: first
        )
    }()
}

/// The line-numbered editor gallery host, which holds the editing binding for the specimen.
private struct GalleryLineNumberedEditor: View {
    @State private var text = "# {{title}}\n\n## Summary\n{{summary}}\n\n## Follow-up owner\n{{owner}}\n\n" +
        "Write one short line for each question that stayed open, and name the person who takes it from here."

    var body: some View {
        VStack(alignment: .leading, spacing: rem(10)) {
            TranscriberLineNumberedEditor(text: $text, highlightedLine: 7, minHeight: rem(234),
                                     placeholder: "Empty layout", accessibilityLabel: "Output layout",
                                     placeholderInks: MeetingTemplatesPageLogic.placeholderInks)
                .frame(width: rem(620))
            TranscriberLineNumberedEditor(text: .constant("# {{title}}\n\n## Summary\n{{summary}}"), isEditable: false,
                                     accessibilityLabel: "Starter layout",
                                     placeholderInks: MeetingTemplatesPageLogic.placeholderInks)
                .frame(width: rem(620))
        }
    }
}

/// A model that never answers, so a chat stays in its streaming state for a picture.
private actor StalledChatGenerator: MeetingTextGenerating {
    func generate(_ request: MeetingTextGenerationRequest) async throws -> String {
        try await Task.sleep(for: .seconds(3_600))
        throw CancellationError()
    }
}
