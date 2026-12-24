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

    @Test("The preset form replaces the lists, saves with its own name and lists clip long prompts")
    func formAndClipping() throws {
        #expect(TranscriptCleanupPromptsManagerLogic.saveTitle(creating: true) == "Create preset")
        #expect(TranscriptCleanupPromptsManagerLogic.heading(creating: true, editing: false) == "New preset")
        #expect(TranscriptCleanupPromptsManagerLogic.heading(creating: false, editing: true) == "Edit preset")
        #expect(TranscriptCleanupPromptsManagerLogic.saveTitle(creating: false) == "Save changes")
        #expect(TranscriptCleanupPromptsManagerLogic.clippedLineCount == 3)
        #expect(TranscriptCleanupPromptsManagerLogic.showFullPrompt == "Show full prompt")

        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/transcript-cleanup-prompts-manager-view.swift"), encoding: .utf8)
        // The form once sat under both lists, below the fold, and Return in the prompt must not save.
        #expect(source.contains("TranscriberSheetFooter(height: 60)"))
        #expect(source.contains(".keyboardShortcut(promptFocused ? nil : .defaultAction)"))
        #expect(source.contains("CleanupPresetPromptText(prompt: prompt)"))
    }

    @Test("The collapsed preview drops blank lines so every line it spends carries words")
    func collapsedPreviewDropsBlankLines() {
        #expect(TranscriptCleanupPromptsManagerLogic.collapsedPreview("One\n\nTwo\n\nThree") == "One\nTwo\nThree")
        #expect(TranscriptCleanupPromptsManagerLogic.collapsedPreview("  One  \n \nTwo") == "One\nTwo")
        #expect(TranscriptCleanupPromptsManagerLogic.collapsedPreview("") == "")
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
