// ───────────────────────────────────────────────────────────────
// MODULE: State Shot Catalog
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Joins the pictures that live outside the shared fixture file, one file per part of the app, so
// two parts can add a picture without editing the same lines.
@testable import TranscriberApp

@MainActor
enum StateShotCatalog {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    static func screens() -> [Shot] {
        let parts: [[Shot]] = [
            FoundationStateShots.screens(),
            MeetingsStateShots.screens(),
            MeetingPageStateShots.screens(),
            NotesStateShots.screens(),
            FloatingStateShots.screens(),
            WidgetsStateShots.screens(),
            SettingsStateShots.screens(),
            ModelsStateShots.screens(),
            TemplatesStateShots.screens(),
            LibraryStateShots.screens(),
            InsightsStateShots.screens(),
            ChatSearchStateShots.screens(),
            SetupSheetStateShots.screens(),
            ControlsStateShots.screens(),
            RowsStateShots.screens(),
            MenusStateShots.screens(),
            FrameStateShots.screens(),
            FormsStateShots.screens(),
            TodayStateShots.screens(),
            DictationsStateShots.screens(),
            RecordingStateShots.screens(),
            NotchStateShots.screens(),
            SidebarStateShots.screens(),
            SystemPanelStateShots.screens(),
        ]
        return parts.flatMap { $0 }
    }

    static func components() -> [Shot] {
        let parts: [[Shot]] = [
            FoundationStateShots.components(),
            MeetingsStateShots.components(),
            MeetingPageStateShots.components(),
            NotesStateShots.components(),
            FloatingStateShots.components(),
            WidgetsStateShots.components(),
            SettingsStateShots.components(),
            ModelsStateShots.components(),
            TemplatesStateShots.components(),
            LibraryStateShots.components(),
            InsightsStateShots.components(),
            ChatSearchStateShots.components(),
            SetupSheetStateShots.components(),
            ControlsStateShots.components(),
            RowsStateShots.components(),
            MenusStateShots.components(),
            FrameStateShots.components(),
            FormsStateShots.components(),
            TodayStateShots.components(),
            DictationsStateShots.components(),
            RecordingStateShots.components(),
            NotchStateShots.components(),
            SidebarStateShots.components(),
            SystemPanelStateShots.components(),
        ]
        return parts.flatMap { $0 }.map { shot in
            guard floating.contains(shot.name) else { return shot }
            return floatingOnPageGround.contains(shot.name) ? shot.atActualSizeOnPageGround() : shot.atActualSize()
        }
    }

    /// The galleries of surfaces that float outside the window and keep their size at every zoom.
    /// A run at another zoom fails when one of them changes by a byte.
    private static let floating: Set<String> = [
        "recording-island-time", "island-paused-clock", "notch-bar-with-panel",
        "notch-instruction-states", "notch-instruction-interaction",
        "quill-answer-long", "quill-answer-footer", "call-notice-inactivity", "meeting-prompt",
        "call-notice-kinds",
        "word-suggestion", "permission-guides", "cotypist-guide",
        "question-panel",
    ]

    /// The floating galleries whose own view paints no ground, so the catalog lays the page
    /// ground under them. An actual-size canvas paints none of its own.
    private static let floatingOnPageGround: Set<String> = ["question-panel"]
}
