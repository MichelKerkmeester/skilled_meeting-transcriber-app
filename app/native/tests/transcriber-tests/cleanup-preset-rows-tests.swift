// ───────────────────────────────────────────────────────────────
// MODULE: Cleanup Preset Row Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

@Suite("Cleanup preset rows")
struct CleanupPresetRowTests {
    @Test("The active preset keeps its badge and loses the dim Use control")
    func activePresetDropsUse() {
        #expect(TranscriptCleanupPromptsManagerLogic.actions(builtIn: true, isActive: true) == [.duplicate])
        #expect(TranscriptCleanupPromptsManagerLogic.actions(builtIn: true, isActive: false) == [.duplicate, .use])
        #expect(TranscriptCleanupPromptsManagerLogic.actions(builtIn: false, isActive: true) == [.edit, .delete])
        #expect(TranscriptCleanupPromptsManagerLogic.actions(builtIn: false, isActive: false) == [.use, .edit, .delete])
        // Duplicate is the first enabled action on the built-in row in both states.
        #expect(TranscriptCleanupPromptsManagerLogic.actions(builtIn: true, isActive: false).first == .duplicate)
        #expect(TranscriptCleanupPromptsManagerLogic.actions(builtIn: true, isActive: true).first == .duplicate)
    }

    @Test("Cleanup presets use sentence case, plain custom guidance and the 720 point reading width")
    func presetCopyAndWrap() {
        #expect(TranscriptCleanupPromptsManagerLogic.title == "Manage cleanup presets")
        #expect(TranscriptCleanupPromptsManagerLogic.detail.contains("Create reusable prompts"))
        #expect(TranscriptCleanupPromptsManagerLogic.emptyGuidance.contains("Duplicate"))
        #expect(TranscriptCleanupPromptsManagerLogic.emptyGuidance.contains("blank"))
        #expect(TranscriberTheme.fixed.readingWidth == 720)
    }
}
