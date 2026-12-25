// ───────────────────────────────────────────────────────────────
// MODULE: Widget Layout Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Combine
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

/// Render and editor checks for the in-app widget system: every kind and look with sample and
/// live data, the reminders states, the system stats watcher, the gallery, the inspector, resize
/// and persistence across screens and window sizes.
@MainActor
@Suite("Widget layout", .serialized)
struct WidgetLayoutTests {
    private let fixedNow = Date(timeIntervalSinceReferenceDate: 1_000_000_000)

    private func scratchDefaults() throws -> (defaults: UserDefaults, name: String) {
        let name = "widget-layout-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        return (defaults, name)
    }

    private func sampleData() -> WidgetData {
        let data = WidgetData()
        data.useSamples(now: fixedNow)
        return data
    }

    private func liveData() throws -> WidgetData {
        let data = WidgetData()
        let attendee = try #require(CalendarAttendee(identifier: "a1", displayName: "Alex Reed", emailAddress: nil))
        let events = [
            UnifiedCalendarEvent(
                id: "live-1",
                title: "Live review",
                startDate: fixedNow.addingTimeInterval(-300),
                endDate: fixedNow.addingTimeInterval(1500),
                isAllDay: false,
                source: .eventKit,
                attendees: [attendee],
                notes: "Fixture notes",
                calendarName: "Work"
            ),
            UnifiedCalendarEvent(
                id: "live-2",
                title: "Later sync",
                startDate: fixedNow.addingTimeInterval(3600),
                endDate: fixedNow.addingTimeInterval(5400),
                isAllDay: false,
                source: .eventKit,
                calendarName: "Work"
            ),
        ]
        data.attach(events, now: fixedNow)
        data.weather = WidgetData.Weather(
            city: "London",
            temperature: 12,
            code: 2,
            sunrise: fixedNow,
            sunset: fixedNow.addingTimeInterval(3600)
        )
        data.battery = WidgetData.Battery(level: 64, charging: true)
        data.track = WidgetData.Track(
            title: "Fixture Song",
            artist: "Fixture Artist",
            playing: true,
            app: "Spotify",
            position: 30,
            duration: 180,
            readAt: fixedNow
        )
        return data
    }

    private func sampleReminders() -> WidgetRemindersSource {
        let source = WidgetRemindersSource(access: .allowed)
        source.items = WidgetRemindersSource.samples(now: fixedNow)
        return source
    }

    private func sampleBluetooth() -> BluetoothAudio {
        let source = FakeBluetoothAudioSource()
        source.setAccess(.unknown)
        return BluetoothAudio(source: source)
    }

    private func render<V: View>(_ view: V, size: CGSize) -> CGImage? {
        let content = view
            .frame(width: size.width, height: size.height)
            .environment(\.colorScheme, .dark)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 1
        return renderer.cgImage
    }

    private func waitUntil(pumping host: NSView, timeout: TimeInterval = 5, _ condition: @MainActor () -> Bool) async -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            host.needsLayout = true
            host.layoutSubtreeIfNeeded()
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(20))
        }
        host.layoutSubtreeIfNeeded()
        return condition()
    }

    @Test("widget fonts scale once with the window zoom")
    func widgetFontsScaleOnce() throws {
        let source = try String(
            contentsOf: URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .appendingPathComponent("sources/native-app/widgets/widget-kinds.swift"),
            encoding: .utf8
        )
        #expect(!source.contains("TranscriberTheme.font(size:"))
        // The one size passed to the unscaled face is a scaled metric already.
        #expect(source.contains("TranscriberTheme.unscaledFont(size: size,"))
    }

    @Test("the widget editor host ticks through a TimelineView while the pane is open")
    func widgetEditorHostTicks() throws {
        let source = try String(
            contentsOf: URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .appendingPathComponent("sources/native-app/widgets/widget-editor.swift"),
            encoding: .utf8
        )
        #expect(source.contains("TimelineView(.periodic(from: Date.now, by: 1))"))
    }

    // MARK: - Kinds

    @Test("every widget kind renders with sample and live data")
    func everyKindRenders() throws {
        let sample = sampleData()
        let live = try liveData()
        let bluetooth = sampleBluetooth()
        for kind in WidgetSpot.Kind.allCases {
            let spot = WidgetSpot(kind: kind)
            let size = WidgetView.natural(spot)
            for (name, data, usesLive) in [("sample", sample, false), ("live", live, true)] {
                let view = WidgetView(
                    spot: spot,
                    data: data,
                    reminders: sampleReminders(),
                    stats: WidgetSystemStats(),
                    bluetooth: bluetooth,
                    live: usesLive,
                    now: fixedNow
                )
                let image = try #require(render(view, size: size), "\(kind.rawValue) \(name) drew nothing")
                #expect(image.width == Int(size.width) && image.height == Int(size.height))
                print("WIDGET-RENDER \(kind.rawValue) \(spot.look) \(name) \(image.width)x\(image.height)")
            }
        }
    }

    @Test("every look and resized box renders with live data")
    func everyLookAndSizeRenders() throws {
        let live = try liveData()
        let bluetooth = sampleBluetooth()
        for kind in WidgetSpot.Kind.allCases {
            let looks = WidgetOptions.styles(for: kind)
            let choices: [String?] = looks.isEmpty ? [nil] : looks.map { Optional($0) }
            for look in choices {
                var spot = WidgetSpot(kind: kind, look: look)
                if kind == .systemStats {
                    spot.options = WidgetOptions(metrics: WidgetOptions.allMetrics)
                }
                let size = WidgetView.natural(spot)
                let view = WidgetView(
                    spot: spot,
                    data: live,
                    reminders: sampleReminders(),
                    stats: WidgetSystemStats(),
                    bluetooth: bluetooth,
                    live: kind != .systemStats && kind != .reminders,
                    now: fixedNow
                )
                let image = try #require(render(view, size: size), "\(kind.rawValue) drew nothing")
                #expect(image.width == Int(size.width) && image.height == Int(size.height))
                print("WIDGET-RENDER \(kind.rawValue) \(spot.look) live \(image.width)x\(image.height)")

                var resized = spot
                resized.w = 320
                resized.h = 200
                resized.size = 1
                let resizedView = WidgetView(
                    spot: resized,
                    data: live,
                    reminders: sampleReminders(),
                    stats: WidgetSystemStats(),
                    bluetooth: bluetooth,
                    live: false,
                    now: fixedNow
                )
                let resizedImage = try #require(render(resizedView, size: CGSize(width: 320, height: 200)))
                #expect(resizedImage.width == 320 && resizedImage.height == 200)
                print("WIDGET-RENDER \(kind.rawValue) \(spot.look) resized \(resizedImage.width)x\(resizedImage.height)")
            }
        }
    }

    @Test("the music widget says that nothing plays or that macOS blocks it, and the reminders widget its access states")
    func emptyAndAccessStatesRender() throws {
        let sample = sampleData()
        let empty = WidgetData()
        let musicSpot = WidgetSpot(kind: .music)
        let musicNatural = WidgetView.natural(musicSpot)
        for blocked in [false, true] {
            empty.musicBlocked = blocked
            let view = WidgetView(
                spot: musicSpot,
                data: empty,
                reminders: sampleReminders(),
                stats: WidgetSystemStats(),
                live: false,
                now: fixedNow
            )
            let image = try #require(render(view, size: musicNatural))
            #expect(image.width == Int(musicNatural.width))
            print("WIDGET-RENDER music \(blocked ? "blocked" : "nothing playing") \(image.width)x\(image.height)")
        }

        let remindersSpot = WidgetSpot(kind: .reminders)
        let remindersNatural = WidgetView.natural(remindersSpot)
        for access in [WidgetRemindersSource.Access.unknown, .allowed, .denied] {
            let source = WidgetRemindersSource(access: access)
            source.items = access == .allowed ? WidgetRemindersSource.samples(now: fixedNow) : []
            let view = WidgetView(
                spot: remindersSpot,
                data: sample,
                reminders: source,
                stats: WidgetSystemStats(),
                live: false,
                now: fixedNow
            )
            let image = try #require(render(view, size: remindersNatural), "reminders \(access) drew nothing")
            #expect(image.width == Int(remindersNatural.width))
            print("WIDGET-RENDER reminders \(access) \(image.width)x\(image.height)")
        }
    }

    // Fails when a kind asks for a larger box than its neighbours, so its whole tile is drawn smaller,
    // or when a low Music tile gives up a button or the bar to stay at full size.
    @Test("a low tile keeps Get ready and Music at full size, and Music keeps every control")
    func lowTilesKeepSizeAndControls() async throws {
        let low = CGSize(width: 182, height: 125)
        let prep = WidgetSpot(kind: .calendar, look: "prep")
        let music = WidgetSpot(kind: .music)
        let compact = WidgetSpot(kind: .music, look: "compact")
        for spot in [prep, music] {
            #expect(WidgetView.contentScale(spot, in: low) == 1, "\(spot.kind.rawValue) is drawn smaller")
        }
        #expect(WidgetView.designBox(compact).height == 68)
        // A page that gives each tile its height still gives Music the room for its tallest form.
        #expect(WidgetView.fullBox(music).height == 150)
        #expect(WidgetView.fullBox(compact).height == 68)
        #expect(WidgetView.fullBox(prep).height == WidgetMetrics.designBox.height)

        let data = sampleData()
        var buttonHeights: [CGFloat] = []
        for height in [low.height, 176] {
            let size = CGSize(width: rem(low.width), height: rem(height))
            let probe = RenderedViewProbe(
                WidgetView(spot: music, data: data, reminders: sampleReminders(), stats: WidgetSystemStats(),
                           live: false, now: fixedNow, box: size),
                width: size.width, height: size.height)
            defer { probe.close() }
            await probe.settle()
            for label in ["Previous track", "Next track", "Playback progress"] {
                #expect(probe.node(label: label) != nil, "\(label) is gone at height \(height)")
            }
            let playPause = try #require(probe.node(label: "Pause") ?? probe.node(label: "Play"))
            buttonHeights.append(playPause.frame.height)
        }
        // The low tile steps down to the smaller buttons, and a tall one keeps the regular ones.
        #expect(buttonHeights.count == 2 && buttonHeights[0] < buttonHeights[1])
    }

    // A card higher than its box pushes its top and bottom out of line with the tiles beside it.
    @Test("in a small well Clock, Weather, Music and Get ready stay as high as their tile")
    func smallWellsKeepTheirHeight() {
        _ = NSApplication.shared
        let data = sampleData()
        let spots = [
            WidgetSpot(kind: .clock), WidgetSpot(kind: .weather), WidgetSpot(kind: .music),
            WidgetSpot(kind: .calendar, look: "prep"),
        ]
        // The design box, a tile of the narrow editor and a tile of the page at 150 percent, at zoom 1.
        for size in [CGSize(width: 168, height: 112), CGSize(width: 178, height: 109), CGSize(width: 181, height: 126)] {
            let box = CGSize(width: rem(size.width), height: rem(size.height))
            for spot in spots {
                let view = WidgetView(spot: spot, data: data, reminders: sampleReminders(), stats: WidgetSystemStats(),
                                      live: false, now: fixedNow, box: box)
                let scale = WidgetView.contentScale(spot, in: box, zoom: rem(1))
                let room = CGSize(width: box.width / scale, height: box.height / scale)
                let taken = NSHostingController(rootView: view.card).sizeThatFits(in: room)
                #expect(abs(taken.height - room.height) < 0.5,
                        "\(spot.kind.rawValue) takes \(taken.height) of \(room.height) in \(size)")
            }
        }
    }

    @Test("Get ready keeps Join beside the title only while the time reads on one line next to it")
    func getReadyMovesJoinToThePeopleLine() async throws {
        let data = sampleData()
        let spot = WidgetSpot(kind: .calendar, look: "prep")
        for (size, beside) in [(CGSize(width: 181, height: 126), false), (CGSize(width: 300, height: 190), true)] {
            let box = CGSize(width: rem(size.width), height: rem(size.height))
            let probe = RenderedViewProbe(
                WidgetView(spot: spot, data: data, reminders: sampleReminders(), stats: WidgetSystemStats(),
                           live: false, now: fixedNow, box: box),
                width: box.width, height: box.height)
            defer { probe.close() }
            await probe.settle()
            let join = try #require(probe.node(label: "Join Design review")).frame
            let wait = try #require(probe.node(containing: "In 1 minute")).frame
            #expect(wait.height < rem(20), "the wait broke into two lines in \(size)")
            #expect((join.minY < wait.maxY && wait.minY < join.maxY) == beside, "Join stands wrong in \(size)")
        }
    }

    @Test("a narrow row keeps the played time alone and then nothing, never a cut time")
    func songTimesAreNeverCut() {
        _ = NSApplication.shared
        let host = NSHostingController(rootView: WidgetSongTimes(position: 94, duration: 480))
        func width(_ room: CGFloat) -> CGFloat { host.sizeThatFits(in: CGSize(width: room, height: rem(20))).width }
        let whole = width(rem(400))
        let alone = width(whole - rem(2))
        #expect(alone > 0 && alone < whole - rem(10), "the row cut both times instead of keeping one")
        #expect(width(rem(8)) == 0)
    }

    @Test("a refused permission reads Review access on every tile that asks for one")
    func refusedAccessReadsOneWay() async {
        let data = sampleData()
        data.musicBlocked = true
        let source = FakeBluetoothAudioSource()
        source.setAccess(.denied)
        let bluetooth = BluetoothAudio(source: source)
        let box = CGSize(width: rem(220), height: rem(140))
        for kind in [WidgetSpot.Kind.reminders, .music, .bluetooth] {
            let probe = RenderedViewProbe(
                WidgetView(spot: WidgetSpot(kind: kind), data: data, reminders: WidgetRemindersSource(access: .denied),
                           stats: WidgetSystemStats(), bluetooth: bluetooth, live: true, now: fixedNow, box: box),
                width: box.width, height: box.height)
            defer { probe.close() }
            await probe.settle()
            #expect(probe.strings.contains("Review access"), "\(kind.rawValue)")
            #expect(!probe.strings.contains("Open Settings"), "\(kind.rawValue)")
        }
    }

    @Test("a tile too low for the glyph says its day is over in the caption of other messages")
    func lowNothingLeftUsesTheCaption() async throws {
        let probe = RenderedViewProbe(WidgetNothingLeft(title: "Nothing else today"), width: rem(160), height: rem(30))
        defer { probe.close() }
        await probe.settle()
        let words = try #require(probe.node(containing: "Nothing else today"))
        #expect(words.frame.height < rem(20))
    }

    // The words take back the plate's negative margin with side padding of their own, so they stand
    // on the rows' left edge instead of hanging into the tile's padding.
    @Test("the Bluetooth count line pads its words inside its plate")
    func bluetoothCountLineIsPadded() async throws {
        let box = CGSize(width: rem(181), height: rem(126))
        let probe = RenderedViewProbe(
            WidgetView(spot: WidgetSpot(kind: .bluetooth), data: sampleData(), reminders: sampleReminders(),
                       stats: WidgetSystemStats(), bluetooth: sampleBluetooth(), live: false, now: fixedNow, box: box),
            width: box.width, height: box.height)
        defer { probe.close() }
        await probe.settle()
        let plate = try #require(probe.node(containing: "3 devices"))
        #expect(plate.label?.hasPrefix("Current output AirPods Pro") == true)
        let font = AppFonts.font(size: TranscriberTheme.textSize(12))
        let words = ["AirPods Pro", "·", "3 devices"]
            .map { ($0 as NSString).size(withAttributes: [.font: font]).width }
            .reduce(TranscriberTheme.glyphSmall + 3 * TranscriberTheme.spacing4, +)
        #expect(plate.frame.width >= words + TranscriberTheme.spacing8)
    }

    @Test("system stats sample only while a widget watches")
    func systemStatsWatcher() throws {
        let stats = WidgetSystemStats()
        #expect(stats.watcherCount == 0)
        #expect(!stats.isSampling)
        stats.start()
        #expect(stats.watcherCount == 1)
        #expect(stats.isSampling)
        stats.start()
        #expect(stats.watcherCount == 2)
        stats.stop()
        #expect(stats.watcherCount == 1)
        #expect(stats.isSampling)
        stats.stop()
        #expect(stats.watcherCount == 0)
        #expect(!stats.isSampling)
        stats.stop()
        #expect(stats.watcherCount == 0)

        #expect(WidgetSystemStats.sampleCPU.count == WidgetSystemStats.length)
        #expect(WidgetSystemStats.rate(500) == "500 B/s")
        #expect(WidgetSystemStats.rate(1_500).hasSuffix("KB/s"))
        #expect(WidgetSystemStats.rate(2_500_000) == "2.5 MB/s")
        #expect(WidgetSystemStats.cpuTicks() != nil)
        #expect(WidgetSystemStats.memoryUsed() != nil)
    }

    @Test("editing a live system widget's rows stops the sampler it started")
    func liveSystemWidgetRowEditStopsSampler() async throws {
        _ = NSApplication.shared
        let stats = WidgetSystemStats()
        let data = sampleData()
        let reminders = sampleReminders()
        var spot = WidgetSpot(kind: .systemStats)
        spot.options = WidgetOptions(metrics: ["cpu"])
        let model = WidgetSpotModel(spot: spot)
        let size = NSSize(width: 320, height: 220)
        let host = NSHostingView(rootView: StatsWidgetHost(model: model, stats: stats, data: data, reminders: reminders)
            .frame(width: size.width, height: size.height))
        host.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
        defer { window.contentView = nil }

        #expect(await waitUntil(pumping: host) { stats.watcherCount == 1 })
        var battery = spot
        battery.options = WidgetOptions(metrics: ["battery"])
        model.spot = battery
        #expect(await waitUntil(pumping: host) { stats.watcherCount == 0 })
    }

    @Test("reminders watchers keep their own list filter and stop one at a time")
    func remindersWatchersKeepLists() {
        let source = WidgetRemindersSource(access: .unknown)
        let work = source.start(list: "Work")
        let home = source.start(list: "Home")
        #expect(source.watcherCount == 2)
        #expect(Set(source.activeLists.compactMap { $0 }) == ["Work", "Home"])
        let workItem = WidgetRemindersSource.Item(id: "w1", title: "Work task", due: fixedNow, list: "Work")
        let homeItem = WidgetRemindersSource.Item(id: "h1", title: "Home task", due: fixedNow, list: "Home")
        source.apply([workItem], for: "Work")
        source.apply([homeItem], for: "Home")
        #expect(source.items(for: "Work").map(\.id) == ["w1"])
        #expect(source.items(for: "Home").map(\.id) == ["h1"])
        #expect(source.items(for: nil).isEmpty)
        source.stop(work)
        #expect(source.watcherCount == 1)
        #expect(source.items(for: "Home").map(\.id) == ["h1"])
        source.stop(home)
        #expect(source.watcherCount == 0)
    }

    @Test("a live system widget without samples shows dashes instead of invented readings")
    func liveSystemWidgetPlaceholder() throws {
        let data = WidgetData()
        data.battery = WidgetData.Battery(level: 50, charging: false)
        var spot = WidgetSpot(kind: .systemStats)
        spot.options = WidgetOptions(metrics: ["cpu", "memory", "network"])
        let size = WidgetView.natural(spot)
        let liveView = WidgetView(spot: spot, data: data, reminders: sampleReminders(), stats: WidgetSystemStats(), live: true, now: fixedNow)
        let previewView = WidgetView(spot: spot, data: data, reminders: sampleReminders(), stats: WidgetSystemStats(), live: false, now: fixedNow)
        let liveImage = try #require(render(liveView, size: size))
        let previewImage = try #require(render(previewView, size: size))
        let livePNG = try #require(NSBitmapImageRep(cgImage: liveImage).representation(using: .png, properties: [:]))
        let previewPNG = try #require(NSBitmapImageRep(cgImage: previewImage).representation(using: .png, properties: [:]))
        #expect(livePNG != previewPNG)
    }

    @Test("the network row names the download and the upload speed")
    func networkNamesBothSpeeds() {
        let both = WidgetSystemStats.network(down: [9, 2_400_000], up: [9, 70_000])
        #expect(both.shown == ["\u{2193} 2.4 MB/s", "\u{2191} 70 KB/s"])
        #expect(both.spoken == "Download 2.4 MB/s, Upload 70 KB/s")
        #expect(WidgetSystemStats.network(down: [], up: []).shown == ["-"])
        // The second line has its room, so a narrow tile cuts neither speed.
        func box(_ metrics: [String]) -> CGFloat {
            var spot = WidgetSpot(kind: .systemStats)
            spot.options = WidgetOptions(metrics: metrics)
            return WidgetView.fullBox(spot).height
        }
        #expect(box(["cpu", "network"]) > box(["cpu", "memory"]))
    }

    // MARK: - Editor

    @Test("the gallery offers Dictation and Weather, and its nine kinds fill the page clear of the agenda")
    func gridAndLocalDictation() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let model = WidgetEditorModel.sample(defaults: defaults, now: fixedNow)
        let page = WidgetEditorModel.defaultPage
        let session = model.session
        session.fit(to: page)
        #expect(WidgetSpot.Kind.gallery.contains(.dictation))
        #expect(WidgetSpot.Kind.gallery.contains(.weather) && WidgetSpot.Kind.gallery.count == 9)
        #expect(Set(WidgetSpot.Kind.groups.flatMap(\.1)) == Set(WidgetSpot.Kind.allCases))
        #expect(model.data.weeklyDictations == 12)
        for screen in WidgetScreen.allCases {
            session.screen = screen
            for kind in WidgetSpot.Kind.gallery { session.add(kind) }
            let boxes = session.widgets.map { WidgetBoardLayout.box($0, in: page) }
            #expect(boxes.count == (screen == .home ? 6 : 9))
            #expect(session.isFull && session.note != nil)
            for (index, box) in boxes.enumerated() {
                #expect(CGRect(origin: .zero, size: page).contains(box))
                #expect(!box.intersects(WidgetEditSession.avoid(on: screen, in: page)))
                #expect(!boxes.prefix(index).contains { $0.intersects(box) })
            }
        }
        session.screen = .widgets
        session.save()
        let stored = MyWidgets(defaults: defaults).widgets(.widgets)
        #expect(stored.map(\.kind) == WidgetSpot.Kind.gallery)
    }

    @Test("the gallery adds every kind, caps the page and keeps the home screen's allowed looks")
    func galleryAddsEveryKind() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let session = WidgetEditSession(store: MyWidgets(defaults: defaults))
        for kind in WidgetSpot.Kind.allCases {
            session.add(kind)
        }
        #expect(session.widgets.map(\.kind) == WidgetSpot.Kind.allCases)
        #expect(session.widgets.allSatisfy { $0.isSized })
        #expect(session.selected == WidgetSpot.Kind.allCases.count - 1)
        #expect(session.isFull)
        #expect(!session.add(.clock))
        #expect(session.widgets.count == WidgetSpot.Kind.allCases.count)
        #expect(session.note != nil)

        session.screen = .home
        #expect(WidgetEditSession.styles(.clock, on: .home) == ["date", "world", "month"])
        #expect(WidgetEditSession.styles(.calendar, on: .home) == ["prep"])
        #expect(WidgetEditSession.hidden(WidgetSpot(kind: .clock), on: .home))
        #expect(WidgetEditSession.hidden(WidgetSpot(kind: .calendar), on: .home))
        #expect(!WidgetEditSession.hidden(WidgetSpot(kind: .weather), on: .home))
        #expect(WidgetEditSession.starter(.clock, on: .home).look == "date")
        #expect(WidgetEditSession.starter(.calendar, on: .home).look == "prep")
        session.add(.clock)
        #expect(session.selectedSpot?.look == "date")
        session.add(.calendar)
        #expect(session.selectedSpot?.look == "prep")
    }

    @Test("the inspector edits, resize clamps and every change persists across a relaunch")
    func inspectorResizeAndPersistence() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let session = WidgetEditSession(store: MyWidgets(defaults: defaults))
        session.add(.clock)
        session.add(.systemStats)
        #expect(session.widgets.count == 2)
        let initial = try #require(session.boards[.widgets]?.first)
        #expect(initial.look == "clock")
        let initialWidth = try #require(initial.w)
        let initialHeight = try #require(initial.h)

        session.update(0) { spot in
            var options = spot.options ?? WidgetOptions()
            options.style = "date"
            options.hours24 = true
            spot.options = options
        }
        session.save()
        let edited = try #require(session.boards[.widgets]?.first)
        #expect(edited.look == "date")
        #expect(edited.options?.hours24 == true)

        session.update(1) { spot in
            spot.options = WidgetOptions(metrics: ["battery", "cpu"])
        }
        session.save()
        #expect(session.boards[.widgets]?.last?.options?.metrics == ["battery", "cpu"])

        session.resize(0, widthSteps: 1, heightSteps: 1)
        session.save()
        let resized = try #require(session.boards[.widgets]?.first)
        #expect((resized.w ?? 0) > initialWidth)
        #expect((resized.h ?? 0) > initialHeight)
        #expect(resized.size == 1)

        let reloaded = MyWidgets(defaults: defaults)
        let reopened = WidgetEditSession(store: reloaded)
        #expect(reopened.widgets.count == 2)
        #expect(reopened.widgets.first?.look == "date")
        #expect(reopened.widgets.first?.options?.hours24 == true)
        #expect(reopened.widgets.first?.w == resized.w)
        #expect(reopened.widgets.first?.h == resized.h)
        #expect(reopened.widgets.last?.options?.metrics == ["battery", "cpu"])

        session.undo()
        #expect(session.boards[.widgets]?.first?.w == initialWidth)
        session.redo()
        #expect(session.boards[.widgets]?.first?.w == resized.w)

        session.resetSize(0)
        session.save()
        #expect(session.boards[.widgets]?.first?.w == initialWidth)
        #expect(session.boards[.widgets]?.first?.h == initialHeight)
        let reloadedAfterReset = MyWidgets(defaults: defaults)
        #expect(reloadedAfterReset.widgets(.widgets).first?.w == initialWidth)

        let homeSession = WidgetEditSession(store: MyWidgets(defaults: defaults))
        homeSession.screen = .home
        homeSession.add(.weather)
        homeSession.save()
        let twoScreens = MyWidgets(defaults: defaults)
        #expect(twoScreens.widgets(.widgets).count == 2)
        #expect(twoScreens.widgets(.home).map(\.kind) == [.weather])
    }

    @Test("a gallery row grows to show its whole description in a narrow column")
    func galleryRowNeverTruncates() {
        func height(_ view: some View, width: CGFloat) -> CGFloat {
            NSHostingController(rootView: view.fixedSize(horizontal: false, vertical: true)).sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude)).height
        }
        let font = TranscriberTheme.metadata()
        let line = height(Text("A\nA").font(font), width: 100) - height(Text("A").font(font), width: 100)
        let wide = height(WidgetGalleryText(kind: .bluetooth), width: 600)
        let narrow = height(WidgetGalleryText(kind: .bluetooth), width: rem(90))
        // One line in the wide panel and a second one in the narrow column, which a limit would cut.
        #expect(narrow - wide >= line - 1)
    }

    @Test("placement adapts across window sizes and saves the new page after an edit")
    func adaptationAcrossWindowSizes() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let page = CGSize(width: 1440, height: 900)
        var clock = WidgetSpot(kind: .clock, look: "date").onGrid()
        clock.x = 0.94
        clock.y = 0.1
        clock.align = "trailing"
        let store = MyWidgets(defaults: defaults)
        store.replace(MyWidgets.Stored(
            boards: [WidgetScreen.widgets.rawValue: [clock]],
            pages: [WidgetScreen.widgets.rawValue: page]
        ))
        let session = WidgetEditSession(store: MyWidgets(defaults: defaults))
        let smaller = CGSize(width: 1000, height: 700)
        session.fit(to: smaller)
        #expect(session.page(for: .widgets) == smaller)
        let adapted = try #require(session.widgets.first)
        let box = WidgetEditSession.box(adapted, natural: WidgetView.estimate(adapted), in: smaller)
        #expect(box.minX >= -1 && box.maxX <= smaller.width + 1)
        #expect(box.minY >= -1 && box.maxY <= smaller.height + 1)
        #expect(box.maxX > smaller.width * 0.8)
        // Saving an unchanged adapted board keeps the page it was laid out on.
        session.save()
        #expect(MyWidgets(defaults: defaults).stored.page(.widgets) == page)
        // An edit on the smaller page persists that page and position.
        session.place(0, x: 0.2, y: 0.2, align: "leading")
        session.save()
        let reloaded = MyWidgets(defaults: defaults)
        #expect(reloaded.stored.page(.widgets) == smaller)
        #expect(reloaded.widgets(.widgets).first?.x == 0.2)
        #expect(reloaded.widgets(.widgets).first?.align == "leading")
    }

    @Test("board layout moves overlapping and off-page widgets onto free grid spots")
    func boardLayoutPlacement() throws {
        let size = CGSize(width: 900, height: 600)
        var first = WidgetSpot(kind: .clock, look: "date")
        first.w = 240
        first.h = 144
        first.x = 0.1
        first.y = 0.2
        var second = first
        second.kind = .weather
        var offPage = first
        offPage.kind = .reminders
        offPage.x = 5
        offPage.y = 5
        let arranged = WidgetBoardLayout.arrange([first, second, offPage], in: size, avoid: .null)
        let boxes = arranged.map { WidgetEditSession.box($0, natural: WidgetView.estimate($0), in: size) }
        for box in boxes {
            #expect(box.minX >= -0.5 && box.maxX <= size.width + 0.5)
            #expect(box.minY >= -0.5 && box.maxY <= size.height + 0.5)
        }
        #expect(arranged.first == first)
        #expect(!boxes[0].insetBy(dx: 1, dy: 1).intersects(boxes[1].insetBy(dx: 1, dy: 1)))

        let avoid = WidgetEditSession.avoid(on: .home, in: size)
        #expect(!avoid.isNull)
        #expect(WidgetEditSession.avoid(on: .widgets, in: size).isNull)
        var small = WidgetSpot(kind: .clock, look: "date")
        small.w = 160
        small.h = 100
        small.x = 0.5
        small.y = 0.5
        let placed = WidgetBoardLayout.arrange([small], in: size, avoid: avoid)
        let placedBox = WidgetEditSession.box(placed[0], natural: WidgetView.estimate(placed[0]), in: size)
        #expect(placedBox.minX >= -0.5 && placedBox.maxX <= size.width + 0.5)
        #expect(placedBox.minY >= -0.5 && placedBox.maxY <= size.height + 0.5)
        #expect(!placedBox.insetBy(dx: 1, dy: 1).intersects(avoid.insetBy(dx: 1, dy: 1)))
    }

    @Test("widget board entries keep stable ids when a widget is removed")
    func boardEntriesKeepStableIDs() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let session = WidgetEditSession(store: MyWidgets(defaults: defaults))
        session.add(.clock)
        session.add(.weather)
        session.add(.music)
        let before = session.ids
        #expect(before.count == 3)
        session.remove(0)
        #expect(session.ids == Array(before.dropFirst()))
        let entries = WidgetBoardView.shownEntries(spots: session.widgets, ids: session.ids, screen: .widgets)
        #expect(entries.map(\.id) == session.ids)
        #expect(entries.map(\.index) == [0, 1])
        session.undo()
        #expect(session.ids == before)
    }

    @Test("a move onto another widget is refused and a free spot is allowed")
    func moveRefusesOverlap() {
        let clock = WidgetSpot(kind: .clock, x: 0.06, y: 0.08)
        let weather = WidgetSpot(kind: .weather, x: 0.06, y: 0.6)
        let widgets = [clock, weather]
        var onto = clock
        onto.y = 0.6
        #expect(WidgetEditorView.collision(onto, at: 0, among: widgets, screen: .widgets)?.kind == .weather)
        var free = clock
        free.x = 0.6
        #expect(WidgetEditorView.collision(free, at: 0, among: widgets, screen: .widgets) == nil)
        #expect(WidgetEditorView.collision(clock, at: 0, among: widgets, screen: .widgets) == nil)
    }

    @Test("a page without room refuses a widget, and alignment and size steps keep the box on the grid")
    func roomAlignmentAndSteps() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let page = WidgetEditorModel.defaultPage
        let session = WidgetEditSession(store: MyWidgets(defaults: defaults))
        session.fit(to: page)
        #expect(session.add(.clock))
        let clock = try #require(session.widgets.first)
        let box = WidgetBoardLayout.box(clock, in: page)
        for align in ["center", "trailing", "leading"] {
            let moved = WidgetBoardLayout.box(WidgetEditSession.aligned(clock, align, in: page), in: page)
            #expect(abs(moved.minX - box.minX) < 0.01 && moved.size == box.size)
        }
        let start = WidgetEditSession.cells(clock, in: page)
        #expect(start.width == 2 && start.height == 2)
        let wide = WidgetEditSession.cells(WidgetEditSession.resized(clock, widthSteps: 1, heightSteps: 0, in: page), in: page)
        #expect(wide.width == 3 && wide.height == 2)
        let small = WidgetEditSession.cells(WidgetEditSession.resized(clock, widthSteps: -5, heightSteps: -5, in: page), in: page)
        #expect(small.width == 1 && small.height == 1)

        session.screen = .home
        for _ in 0..<3 { #expect(session.add(.dictation)) }
        for index in session.widgets.indices {
            session.update(index) { $0 = WidgetEditSession.standardSize($0, in: page); $0.h = 434 }
        }
        session.remove(1)
        #expect(!session.isFull)
        session.place(0, x: 0.004, y: 0.25, align: "leading")
        session.place(1, x: 0.675, y: 0.25, align: "leading")
        let before = session.widgets.count
        #expect(!session.add(.dictation))
        #expect(session.widgets.count == before)
    }

    @Test("the week behind the dictation bars has seven days from the locale's first weekday")
    func dictationWeek() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Amsterdam"))
        calendar.firstWeekday = 2
        // The clocks change on the last Sunday of March, so day lengths differ inside this week.
        let sunday = try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: 29, hour: 12)))
        let days = WidgetData.weekDays(of: sunday, calendar: calendar)
        #expect(days.count == 7)
        #expect(days.map { calendar.component(.day, from: $0) } == Array(23...29))
        #expect(days.allSatisfy { calendar.component(.hour, from: $0) == 0 })
    }

    @Test("the widget editor, board and gallery render at fixed sizes")
    func editorViewsRender() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let model = WidgetEditorModel.sample(defaults: defaults, now: fixedNow)
        for kind in WidgetSpot.Kind.allCases {
            model.session.add(kind)
        }
        model.session.selected = 0
        for size in [CGSize(width: 900, height: 900), CGSize(width: 520, height: 900)] {
            let editor = WidgetEditorView(
                session: model.session,
                data: model.data,
                reminders: model.reminders,
                stats: model.stats,
                live: false,
                now: fixedNow
            )
            let image = try #require(render(editor, size: size), "editor \(size.width) drew nothing")
            #expect(image.width == Int(size.width) && image.height == Int(size.height))
            print("WIDGET-RENDER editor \(Int(size.width))x\(Int(size.height))")
        }

        let board = WidgetBoardView(
            spots: model.session.widgets,
            fromPage: model.session.page(for: .widgets),
            screen: .widgets,
            data: model.data,
            reminders: model.reminders,
            stats: model.stats,
            style: model.session.style,
            live: false,
            now: fixedNow,
            selected: 0
        )
        for size in [CGSize(width: 640, height: 360), CGSize(width: 480, height: 300)] {
            let image = try #require(render(board, size: size), "board \(size.width) drew nothing")
            #expect(image.width == Int(size.width) && image.height == Int(size.height))
            print("WIDGET-RENDER board \(Int(size.width))x\(Int(size.height))")
        }
    }


    @Test("a refused move renders the warning line the real flow builds, naming the tile")
    func refusedStepNamesTheTile() async throws {
        try await expectRenderedRefusedStepNamesTheTile()
    }

    @Test("every switch of the compact inspector fits the room its form promises, with its caption")
    func inspectorFormFits() {
        func width(_ titles: [String]) -> CGFloat {
            NSHostingController(rootView: TranscriberSegmentedControl(options: titles, selection: .constant(titles[0]),
                                                                      accessibilityLabel: "Fixture", size: .compact, title: { $0 }))
                .sizeThatFits(in: CGSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)).width
        }
        let caption = WidgetEditorMetrics.captionWidth + TranscriberTheme.spacing8
        for titles in [["Left", "Centre", "Right"], ["None", "Solid"], ["Next meeting", "A date"]] {
            #expect(width(titles) + caption <= WidgetEditorMetrics.optionRowWidth, "\(titles) is cut")
        }
        for kind in WidgetSpot.Kind.allCases {
            let looks = WidgetEditSession.styles(kind, on: .widgets)
            guard looks.count > 1 else { continue }
            let picker = width(looks.map(WidgetOptions.styleLabel))
            #expect(picker <= WidgetEditorMetrics.looksWidth, "\(kind) runs over its column")
            #expect(picker + caption <= (looks.count > 3 ? WidgetEditorMetrics.looksRowWidth : WidgetEditorMetrics.optionRowWidth))
        }
    }

    @Test("the compact inspector moves its captions above, then stands in one column, as the room goes")
    func inspectorForms() {
        let wide = WidgetInspectorForm(column: rem(316), looks: 4)
        #expect(!wide.isOneColumn && !wide.captionsAbove && wide.steppersShareLine)
        // The editor in the smallest window.
        for looks in [0, 2, 4] {
            let small = WidgetInspectorForm(column: rem(216), looks: looks)
            #expect(!small.isOneColumn && small.captionsAbove && !small.steppersShareLine)
        }
        #expect(!WidgetInspectorForm(column: rem(260), looks: 2).captionsAbove)
        #expect(WidgetInspectorForm(column: rem(260), looks: 4).captionsAbove)
        // Four looks in a narrow column take a row of their own, so no name is cut.
        #expect(WidgetInspectorForm(column: rem(216), looks: 4).displayStandsAlone)
        #expect(!WidgetInspectorForm(column: rem(216), looks: 2).displayStandsAlone)
        #expect(!WidgetInspectorForm(column: rem(316), looks: 4).displayStandsAlone)
        // One column has the room of both, so its captions stand beside again.
        let one = WidgetInspectorForm(column: rem(180), looks: 4)
        #expect(!one.displayStandsAlone)
        #expect(one.isOneColumn && !one.captionsAbove && one.steppersShareLine)
    }

    @Test("the widget editor narrows again after it has been wide")
    func editorNarrows() async throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let model = WidgetEditorModel.sample(defaults: defaults, now: fixedNow)
        model.session.add(.clock)
        final class Reading { var width: CGFloat = 0 }
        let reading = Reading()
        let editor = WidgetEditorView(session: model.session, data: model.data, reminders: model.reminders,
                                      stats: model.stats, live: false, now: fixedNow)
            .background { GeometryReader { proxy in Color.clear.onChange(of: proxy.size.width, initial: true) { _, width in reading.width = width } } }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        let host = NSHostingView(rootView: editor)
        host.sizingOptions = []
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1100, height: 900), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        defer { window.contentView = nil }
        #expect(await waitUntil(pumping: host) { abs(reading.width - 1100) < 1 })
        window.setContentSize(NSSize(width: 700, height: 900))
        #expect(await waitUntil(pumping: host) { abs(reading.width - 700) < 1 }, "still \(reading.width) wide")
    }

    @Test("beside the inspector the hint stands one gap under the line of a taller inspector card")
    func boardColumnEndsWithTheInspector() async throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let model = WidgetEditorModel.sample(defaults: defaults, now: fixedNow)
        model.session.fit(to: WidgetEditorModel.defaultPage)
        // A countdown to a date has the most options, so its inspector stands taller than the board.
        var countdown = WidgetSpot(kind: .upNext, look: "countdown")
        countdown.options?.target = WidgetOptions.target(fixedNow.addingTimeInterval(9 * 86_400))
        countdown.options?.label = "Launch day"
        model.session.add(countdown.kind)
        model.session.update(0) { $0.options = countdown.options }
        model.session.selected = 0
        let probe = RenderedViewProbe(
            WidgetEditorView(session: model.session, data: model.data, reminders: model.reminders, stats: model.stats,
                             live: false, now: fixedNow),
            width: 900, height: 1_200
        )
        await probe.settle()
        defer { probe.close() }
        let hint = try #require(probe.node(containing: "Drag to arrange"))
        // Done closes the inspector, one inset above the bottom of its card. Screen y grows upwards.
        let done = try #require(probe.node(label: "Done"))
        let cardBottom = done.frame.minY - WidgetEditorMetrics.panelInset
        #expect(abs(cardBottom - hint.frame.maxY - TranscriberTheme.spacing8) <= 2, "hint \(hint.frame.maxY), card \(cardBottom)")
    }

    @Test("a calendar card too narrow for its title and actions trails them on the content's right line",
          arguments: [CGFloat(372), 220])
    func wrappedCalendarActionsTrail(width: CGFloat) async throws {
        let card = CalendarCard(title: "Calendar accounts") {
            Button {} label: { TranscriberButtonLabel("Connect Google") }
                .buttonStyle(.transcriber(.secondary, size: .regular))
            Button {} label: { TranscriberButtonLabel("Connect Microsoft") }
                .buttonStyle(.transcriber(.secondary, size: .regular))
        } content: {
            EmptyView()
        }
        let probe = RenderedViewProbe(card, width: rem(width), height: rem(200))
        await probe.settle()
        defer { probe.close() }
        let title = try #require(probe.node(containing: "Calendar accounts"))
        let google = try #require(probe.node(label: "Connect Google"))
        let microsoft = try #require(probe.node(label: "Connect Microsoft"))
        let rightLine = probe.window.frame.maxX - CalendarCardMetrics.innerPadding
        #expect(microsoft.frame.maxY <= title.frame.minY, "the actions did not wrap")
        #expect(abs(microsoft.frame.maxX - rightLine) <= 1.5, "\(microsoft.frame.maxX) of \(rightLine)")
        // Under each other, both end on that line.
        if google.frame.minY >= microsoft.frame.maxY {
            #expect(abs(google.frame.maxX - rightLine) <= 1.5, "\(google.frame.maxX) of \(rightLine)")
        }
    }

    @Test("the arrow keys reach the nearest widget on that side and stop at the edge")
    func keyboardNeighbours() {
        func spot(_ x: Double, _ y: Double) -> WidgetSpot {
            var spot = WidgetSpot(kind: .clock)
            spot.x = x
            spot.y = y
            return spot
        }
        let page = CGSize(width: 1200, height: 800)
        let spots = [spot(0.1, 0.1), spot(0.6, 0.1), spot(0.1, 0.6)]
        func go(_ from: Int, _ columns: Int, _ rows: Int) -> Int? {
            WidgetBoardView.neighbour(of: from, columns: columns, rows: rows, spots: spots, screen: .widgets, page: page)
        }
        #expect(go(0, 1, 0) == 1 && go(0, 0, 1) == 2)
        #expect(go(1, -1, 0) == 0 && go(2, 0, -1) == 0)
        #expect(go(0, -1, 0) == nil && go(0, 0, -1) == nil && go(9, 1, 0) == nil)
        #expect(WidgetBoardView.firstEntry(spots: spots.reversed(), screen: .widgets, page: page) == 2)
    }
}


@MainActor
private final class WidgetSpotModel: ObservableObject {
    @Published var spot: WidgetSpot

    init(spot: WidgetSpot) {
        self.spot = spot
    }
}

private struct StatsWidgetHost: View {
    @ObservedObject var model: WidgetSpotModel
    let stats: WidgetSystemStats
    let data: WidgetData
    let reminders: WidgetRemindersSource

    var body: some View {
        WidgetView(
            spot: model.spot,
            data: data,
            reminders: reminders,
            stats: stats,
            live: true,
            now: Date(timeIntervalSinceReferenceDate: 1_000_000_000)
        )
    }
}
