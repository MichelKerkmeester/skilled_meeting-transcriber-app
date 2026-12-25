// ───────────────────────────────────────────────────────────────
// MODULE: Forms State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the states of fields, notices, empty places and sheets, for the screenshot reference. Every
// name, title and address in them is invented.
import SwiftUI
import Testing
@testable import TranscriberApp

@MainActor
enum FormsStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    static func screens() -> [Shot] { [] }

    static func components() -> [Shot] {
        [
            gallery("form-settings-rows", "Settings rows in a card: one line, two lines with the switch in the middle, three lines with it on the first, permissions in both states on one column, and the loading stand-in under them", width: 760) {
                AnyView(settingsRows)
            },
            gallery("form-skeleton-narrow", "The loading stand-in in a narrow form: each menu bar under its label bar, each switch bar beside it", width: 420) {
                AnyView(SettingsFormSkeleton()
                    .environment(\.settingsGroupStyle, .formCard)
                    .environment(\.settingsStacksControls, true))
            },
            gallery("form-progress-and-rows", "The progress bar at none, a third and all, and skeleton rows of 36 and 44 points", width: 620) {
                AnyView(VStack(alignment: .leading, spacing: rem(16)) {
                    TranscriberProgressBar(fraction: 0)
                    TranscriberProgressBar(fraction: 0.34)
                    TranscriberProgressBar(fraction: 1)
                    TranscriberSkeletonRows(count: 3)
                    TranscriberSkeletonRows(count: 3, height: .double)
                })
            },
            gallery("form-sheet-footers", "The footer bars of a sheet at 60 and 50 points", width: 620) {
                AnyView(VStack(spacing: rem(16)) {
                    footer(height: 60)
                    footer(height: 50)
                })
            },
            gallery("form-slider-steps", "The stepped slider on its middle step: a tick standing proud of the track at every stop, brighter up to the thumb", width: 420) {
                AnyView(sliderSteps)
            },
        ]
    }

    private static var sliderSteps: some View {
        TranscriberSteppedSlider(label: "Thinking", steps: [
            .init(value: "none", title: "None"),
            .init(value: "low", title: "Low"),
            .init(value: "medium", title: "Medium"),
            .init(value: "high", title: "High"),
            .init(value: "maximum", title: "Maximum"),
        ], selection: .constant(Optional("medium")))
            .frame(width: rem(320))
    }

    private static var settingsRows: some View {
        VStack(alignment: .leading, spacing: 0) {
            SettingsGroup(title: "Startup") {
                SettingsRow(label: "Launch at login", controlWidth: nil) { toggle }
                SettingsDivider()
                SettingsRow(label: "Open in the menu bar", description: "The window stays closed.",
                            controlWidth: nil) { toggle }
                SettingsDivider()
                SettingsRow(label: "Keep recordings", description: "Saved recordings stay on this Mac until you delete them.\nThey are never sent anywhere.",
                            controlWidth: nil) { toggle }
                SettingsDivider()
                SettingsRow(label: "Microphone", controlWidth: nil) { permission(granted: false) }
                SettingsDivider()
                SettingsRow(label: "Calendars", controlWidth: nil) { permission(granted: true) }
            }
            SettingsFormSkeleton()
        }
        .environment(\.settingsGroupStyle, .formCard)
    }

    // The mark before each status shows whether both states hold one column.
    private static func permission(granted: Bool) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberIcon(.arrowSquareOut, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textTertiary)
            SettingsPermissionStatus(granted: granted) {}
        }
    }

    private static var toggle: some View {
        Toggle("", isOn: .constant(true))
            .toggleStyle(.transcriberSwitch)
            .labelsHidden()
            .controlSize(.small)
    }

    private static func footer(height: CGFloat) -> some View {
        TranscriberSheetFooter(height: height) {
            Spacer()
            Button {} label: { TranscriberSheetActionLabel("Cancel") }
                .buttonStyle(.transcriber(.secondary))
            Button {} label: { TranscriberSheetActionLabel("Save") }
                .buttonStyle(.transcriber(.primary))
        }
    }

    private static func gallery(_ name: String, _ state: String, width: CGFloat, _ view: @escaping () -> AnyView) -> Shot {
        .init(name: name, state: state, fitWidth: width, view: { _ in
            AnyView(view().padding(rem(20)).frame(maxWidth: .infinity, alignment: .topLeading)
                .background(TranscriberTheme.backgroundBase))
        }, canvas: .sheet, clearMargin: 20)
    }
}

@Suite("Form parts")
@MainActor
struct FormPartsStateTests {
    // Fails when an empty block leaves 45 percent of the pane or climbs into the header.
    @Test("the empty block stands at 45 percent and never closer than the least top while there is room")
    func emptyPlacement() {
        #expect(TranscriberEmptyPlacementLogic.top(content: 100, height: 600, centre: 0.45, minimum: 48, floor: 16) == 220)
        #expect(TranscriberEmptyPlacementLogic.top(content: 500, height: 600, centre: 0.45, minimum: 48, floor: 16) == 48)
    }

    // Fails when a low pane under a banner pushes the block's button past the window edge.
    @Test("a pane too low for the least top keeps the whole block in view")
    func emptyPlacementInALowPane() {
        #expect(TranscriberEmptyPlacementLogic.top(content: 225, height: 263, centre: 0.45, minimum: 72, floor: 24) == 19)
        #expect(TranscriberEmptyPlacementLogic.top(content: 300, height: 320, centre: 0.45, minimum: 48, floor: 16) == 10)
        #expect(TranscriberEmptyPlacementLogic.top(content: 400, height: 320, centre: 0.45, minimum: 48, floor: 16) == 0)
    }

    @Test("a stepped slider mark stands proud of the track as a tick, not a disc inside it")
    func sliderMarksStandProud() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("native/sources/native-app")
        let slider = try String(contentsOf: root.appendingPathComponent("design-system/molecules/stepped-slider.swift"),
                                encoding: .utf8)
        #expect(slider.contains("static let markWidth: CGFloat = 2"))
        #expect(slider.contains("static let markHeight: CGFloat = 8"))
        #expect(slider.contains("Capsule()"))
        #expect(!slider.contains(".frame(width: TranscriberTheme.spacing4, height: TranscriberTheme.spacing4)"))
    }

    @Test("the progress bar holds its value between none and all")
    func progressClamps() {
        #expect(TranscriberProgressBar.clamped(-1) == 0)
        #expect(TranscriberProgressBar.clamped(2) == 1)
        #expect(TranscriberProgressBar.clamped(.nan) == 0)
    }
}
