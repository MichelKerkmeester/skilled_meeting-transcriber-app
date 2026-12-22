// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Templates Page Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("Meeting templates page")
struct MeetingTemplatesPageTests {

    @Test("Templates sidebar destination sits under Library beside Meetings")
    func sidebarDestinationSitsUnderLibrary() throws {
        #expect(DashboardTab(rawValue: "templates") == .templates)
        #expect(DashboardTab.templates.sidebarLabel == "Templates")
        #expect(!DashboardTab.templates.sidebarIcon.isEmpty)
        #expect(SidebarSection.of(.templates) == .library)
        let templates = try #require(SidebarOrder.defaults.firstIndex(of: .templates))
        let meetings = try #require(SidebarOrder.defaults.firstIndex(of: .meetings))
        let people = try #require(SidebarOrder.defaults.firstIndex(of: .people))
        #expect(templates == meetings + 1)
        #expect(people == templates + 1)

        let sections = SidebarOrder.sections(from: "")
        #expect(sections.map(\.section) == [.library, .capture])
        #expect(sections[0].tabs == [.meetings, .templates, .people, .dictionary])

        // A saved order from before Templates existed gains it once and keeps the rest.
        let restored = SidebarOrder.tabs(from: "meetingChat,dictations,meetings,dictionary")
        #expect(restored.filter { $0 == .templates }.count == 1)
        #expect(restored.count == SidebarOrder.defaults.count)
        #expect(Array(restored.suffix(2)) == [.templates, .people])
    }

    @Test("The manager empty state leads with New template and defers Export until a custom template exists")
    func managerEmptyStateAndExportAvailability() {
        #expect(MeetingTemplatesManagerLogic.title == "Meeting templates")
        #expect(MeetingTemplatesManagerLogic.emptyTitle == "Create your first template")
        #expect(MeetingTemplatesManagerLogic.emptyDetail.contains("Reuse instructions in Chat and meeting summaries"))
        #expect(!MeetingTemplatesManagerLogic.emptySymbol.isEmpty)
        // Drawn order keeps Import left and New template right; Tab reaches creation first.
        #expect(MeetingTemplatesManagerLogic.emptyStateVisualOrder == [.importTemplates, .newTemplate])
        #expect(MeetingTemplatesManagerLogic.emptyStateFocusOrder == [.newTemplate, .importTemplates])
        // An empty sheet has only Done in the header, and Export waits for a custom template.
        #expect(MeetingTemplatesManagerLogic.headerActions(hasCustomTemplates: false).isEmpty)
        #expect(!MeetingTemplatesManagerLogic.showsExport(hasCustomTemplates: false))
        #expect(MeetingTemplatesManagerLogic.showsExport(hasCustomTemplates: true))
        #expect(MeetingTemplatesManagerLogic.headerActions(hasCustomTemplates: true) == [.importTemplates, .exportTemplates, .newTemplate])
    }

    @Test("Duplicate naming makes unique copy names")
    func duplicateNamingMakesUniqueCopies() {
        #expect(MeetingTemplatesPageLogic.duplicatedName(for: "Fixture Follow-up", existingNames: []) == "Fixture Follow-up Copy")
        #expect(
            MeetingTemplatesPageLogic.duplicatedName(
                for: "Fixture Follow-up",
                existingNames: ["Fixture Follow-up Copy"]
            ) == "Fixture Follow-up Copy 2"
        )
        #expect(
            MeetingTemplatesPageLogic.duplicatedName(
                for: "Fixture Follow-up",
                existingNames: ["fixture follow-up copy", "Fixture Follow-up Copy 2"]
            ) == "Fixture Follow-up Copy 3"
        )
        #expect(MeetingTemplatesPageLogic.duplicatedName(for: "  ", existingNames: []) == "Template Copy")
    }

    @Test("Reorder moves stay within custom bounds")
    func reorderMovesStayWithinBounds() {
        let items = ["first", "second", "third"]
        #expect(MeetingTemplatesPageLogic.destinationIndex(from: 0, direction: .up, count: 3) == nil)
        #expect(MeetingTemplatesPageLogic.destinationIndex(from: 2, direction: .down, count: 3) == nil)
        #expect(MeetingTemplatesPageLogic.destinationIndex(from: 0, direction: .down, count: 3) == 1)
        #expect(MeetingTemplatesPageLogic.destinationIndex(from: 2, direction: .up, count: 3) == 1)
        #expect(MeetingTemplatesPageLogic.destinationIndex(from: 0, direction: .down, count: 1) == nil)
        #expect(MeetingTemplatesPageLogic.moved(items, at: 0, direction: .down) == ["second", "first", "third"])
        #expect(MeetingTemplatesPageLogic.moved(items, at: 2, direction: .up) == ["first", "third", "second"])
        #expect(MeetingTemplatesPageLogic.moved(items, at: 0, direction: .up) == items)
        #expect(MeetingTemplatesPageLogic.moved(items, at: 2, direction: .down) == items)
    }

    @Test("Dirty guard compares the draft to the stored template")
    func dirtyGuardComparesDraftToStored() {
        let original = MeetingTemplatesPageLogic.Draft(
            id: "custom-1",
            name: "Fixture Follow-up",
            prompt: "Prompt",
            icon: "square.and.pencil",
            skeleton: "# {{title}}"
        )
        #expect(!MeetingTemplatesPageLogic.isDirty(draft: original, original: original))
        var edited = original
        edited.prompt = "Changed"
        #expect(MeetingTemplatesPageLogic.isDirty(draft: edited, original: original))

        let emptyNew = MeetingTemplatesPageLogic.Draft()
        #expect(!MeetingTemplatesPageLogic.isDirty(draft: emptyNew, original: nil))
        var typedNew = emptyNew
        typedNew.name = "New template"
        #expect(MeetingTemplatesPageLogic.isDirty(draft: typedNew, original: nil))
        var iconOnly = emptyNew
        iconOnly.icon = "calendar"
        #expect(MeetingTemplatesPageLogic.isDirty(draft: iconOnly, original: nil))
    }

    @Test("Save validation requires a name and one of prompt or skeleton")
    func saveValidationGatesSave() {
        let empty = MeetingTemplatesPageLogic.validateSave(name: " ", prompt: " ", skeleton: " ")
        #expect(empty.nameError)
        #expect(empty.contentError)
        #expect(!empty.canSave)
        #expect(empty.normalizedSkeleton == nil)

        let promptOnly = MeetingTemplatesPageLogic.validateSave(name: "Fixture", prompt: "Prompt", skeleton: "  \n")
        #expect(promptOnly.canSave)
        #expect(promptOnly.normalizedSkeleton == nil)

        let skeletonOnly = MeetingTemplatesPageLogic.validateSave(name: "Fixture", prompt: " ", skeleton: "# {{title}}\n{{summary}}")
        #expect(skeletonOnly.canSave)
        #expect(!skeletonOnly.contentError)
        #expect(skeletonOnly.normalizedSkeleton == "# {{title}}\n{{summary}}")

        let invalidSkeleton = MeetingTemplatesPageLogic.validateSave(name: "Fixture", prompt: "", skeleton: "# {{owner}}")
        #expect(!invalidSkeleton.canSave)
        #expect(invalidSkeleton.skeletonDiagnostics.count == 1)
        #expect(invalidSkeleton.skeletonDiagnostics[0].isUnknownPlaceholder)

        let typoSkeleton = MeetingTemplatesPageLogic.validateSave(name: "Fixture", prompt: "", skeleton: "# {{titel}}")
        #expect(!typoSkeleton.canSave)
        #expect(typoSkeleton.skeletonDiagnostics.count == 1)
        #expect(typoSkeleton.skeletonDiagnostics[0].message.contains("{{titel}}"))
        #expect(typoSkeleton.skeletonDiagnostics[0].message.contains("Nearest allowed placeholder: {{title}}."))
        #expect(!typoSkeleton.skeletonDiagnostics[0].message.contains("attendees"))
    }

    @Test("Deleting the default resets the default to Auto")
    func deletingDefaultResetsToAuto() {
        #expect(
            MeetingTemplatesPageLogic.defaultTemplateIDAfterDelete(deletedID: "custom-1", currentDefaultID: "custom-1") == MeetingTemplates.autoID
        )
        #expect(
            MeetingTemplatesPageLogic.defaultTemplateIDAfterDelete(deletedID: "custom-2", currentDefaultID: "custom-1") == "custom-1"
        )
    }

    @Test("Selection reconciles to the nearest custom row or the first starter")
    func selectionReconcilesAfterDelete() {
        let starters = ["auto", "one-to-one"]
        #expect(
            MeetingTemplatesPageLogic.reconciledSelection(
                selectedID: "custom-2",
                previousOrder: ["custom-1", "custom-2", "custom-3"],
                newOrder: ["custom-1", "custom-3"],
                starterIDs: starters
            ) == "custom-3"
        )
        #expect(
            MeetingTemplatesPageLogic.reconciledSelection(
                selectedID: "custom-1",
                previousOrder: ["custom-1", "custom-2"],
                newOrder: ["custom-2"],
                starterIDs: starters
            ) == "custom-2"
        )
        #expect(
            MeetingTemplatesPageLogic.reconciledSelection(
                selectedID: "custom-1",
                previousOrder: ["custom-1"],
                newOrder: [],
                starterIDs: starters
            ) == "auto"
        )
        #expect(MeetingTemplatesPageLogic.reconciledSelection(selectedID: nil, previousOrder: [], newOrder: [], starterIDs: starters) == nil)
    }

    @Test("Import banner maps errors and counts to the page banner")
    func importBannerMapsMessages() {
        let imported = MeetingTemplatesPageLogic.importBanner(
            for: "Imported 1 new, updated 1, skipped 0 templates. Replaced the prompt, skeleton or icon of: Weekly."
        )
        #expect(!imported.isError)
        #expect(imported.message.hasPrefix("Imported 1 new"))

        let refused = MeetingTemplatesPageLogic.importBanner(
            for: "Could not import the templates. This template file was made with a newer version of Skilled Transcriber (version 3; this app reads up to version 2)."
        )
        #expect(refused.isError)
        #expect(refused.message.contains("newer version"))

        let skipped = MeetingTemplatesPageLogic.importBanner(for: "The selected file did not contain any templates.")
        #expect(!skipped.isError)
    }

    @Test("Fixture preview selection defaults to the planning fixture")
    func fixtureSelectionDefaultsToPlanning() {
        #expect(MeetingTemplatesPageLogic.defaultFixture().title == "Fixture Planning Session")
        #expect(MeetingTemplatesPageLogic.fixture(id: "fixture-customer-call").title == "Fixture Customer Call")
        #expect(MeetingTemplatesPageLogic.fixture(id: "missing").id == MeetingTemplatesPageLogic.defaultFixture().id)
    }

    @Test("Skeleton helpers detect placeholders and build from prompt headings")
    func skeletonHelpers() {
        #expect(!MeetingTemplatesPageLogic.skeletonContainsPlaceholder("Plain skeleton"))
        #expect(MeetingTemplatesPageLogic.skeletonContainsPlaceholder("# {{title}}"))
        #expect(!MeetingTemplatesPageLogic.skeletonContainsPlaceholder("{{{{title}}}}"))

        #expect(MeetingTemplatesPageLogic.skeletonFromPromptHeadings("No headings here") == nil)
        let generated = MeetingTemplatesPageLogic.skeletonFromPromptHeadings(
            "## Summary\nA short summary.\n\n## Action Items\n- tasks\n\n## Decisions\n- calls"
        )
        #expect(generated != nil)
        #expect(generated!.contains("## Summary\n{{summary}}"))
        #expect(generated!.contains("## Action Items\n{{action_items}}"))
        #expect(generated!.contains("## Decisions\n{{decisions}}"))
        #expect(MeetingTemplateSkeletonValidator.isValid(generated))
        #expect(MeetingTemplateSkeletonValidator.isValid(MeetingTemplatesPageLogic.starterSkeleton()))
    }

    @Test("Page switches to a single column below the narrow threshold")
    func narrowThreshold() {
        #expect(!MeetingTemplatesPageLogic.showsSingleColumn(width: 900))
        #expect(MeetingTemplatesPageLogic.showsSingleColumn(width: 899))
        #expect(!MeetingTemplatesPageLogic.showsSingleColumn(width: 1200))
        #expect(MeetingTemplatesPageLogic.minimumWindowWidth == DashboardWindowLayout.minimumContentWidth)
        #expect(MeetingTemplatesPageLogic.minimumWindowHeight == DashboardWindowLayout.minimumContentHeight)
        #expect(MeetingTemplatesPageLogic.minimumWindowWidth == 520)
        #expect(MeetingTemplatesPageLogic.minimumWindowHeight == 600)
    }

    @Test("Placeholder fallback puts the token on its own line")
    func placeholderFallbackStartsANewLine() {
        #expect(MeetingTemplatesPageLogic.appendingPlaceholder("{{title}}", to: "") == "{{title}}")
        #expect(MeetingTemplatesPageLogic.appendingPlaceholder("{{summary}}", to: "## Summary\n") == "## Summary\n{{summary}}")
        #expect(MeetingTemplatesPageLogic.appendingPlaceholder("{{summary}}", to: "## Summary") == "## Summary\n{{summary}}")
    }

    @Test("Validation summary agrees with the error count")
    func validationSummaryAgrees() {
        #expect(MeetingTemplatesPageLogic.validationSummary(errorCount: 1) == "1 placeholder error blocks saving.")
        #expect(MeetingTemplatesPageLogic.validationSummary(errorCount: 2) == "2 placeholder errors block saving.")
    }

    @Test("Bar count line names custom templates and starters")
    func countLine() {
        #expect(MeetingTemplatesPageLogic.countLine(customCount: 2, starterCount: 6) == "2 custom, 6 starters")
        #expect(MeetingTemplatesPageLogic.countLine(customCount: 0, starterCount: 1) == "0 custom, 1 starter")
    }

    @Test("An empty custom list opens on Auto, an existing selection stays")
    func initialSelectionPrefersAuto() {
        #expect(MeetingTemplatesPageLogic.initialSelection(current: nil, hasDraft: false, customIDs: []) == MeetingTemplates.autoID)
        #expect(MeetingTemplatesPageLogic.initialSelection(current: nil, hasDraft: false, customIDs: ["custom-1"]) == nil)
        #expect(MeetingTemplatesPageLogic.initialSelection(current: "custom-1", hasDraft: false, customIDs: []) == "custom-1")
        #expect(MeetingTemplatesPageLogic.initialSelection(current: nil, hasDraft: true, customIDs: []) == nil)
    }

    @Test("Primary action follows the selection and the draft")
    func primaryActionFollowsSelection() {
        #expect(MeetingTemplatesPageLogic.primaryAction(hasDraft: false, isNewDraft: false, isDirty: false, starterSelected: true) == .duplicate)
        #expect(MeetingTemplatesPageLogic.primaryAction(hasDraft: true, isNewDraft: false, isDirty: false, starterSelected: false) == .edit)
        #expect(MeetingTemplatesPageLogic.primaryAction(hasDraft: true, isNewDraft: false, isDirty: true, starterSelected: false) == .save)
        #expect(MeetingTemplatesPageLogic.primaryAction(hasDraft: true, isNewDraft: true, isDirty: false, starterSelected: false) == .save)
        #expect(MeetingTemplatesPageLogic.primaryAction(hasDraft: false, isNewDraft: false, isDirty: false, starterSelected: false) == nil)
    }
}

// MARK: - 13. LIBRARY PAGE BEHAVIOR
extension MeetingTemplatesPageTests {
    private func invalidSkeleton(lineCount: Int = 11) -> String {
        var lines = ["# {{title}}", "", "Date: {{date}} >> {{attendees}}"]
        for index in 4...lineCount { lines.append("Line \(index)") }
        lines.append("{{owner}}")
        return lines.joined(separator: "\n")
    }

    @Test("An invalid layout names the unknown placeholder with its Remove line repair")
    func validationNamesUnknownPlaceholder() throws {
        let skeleton = "# {{title}}\n\n{{owner}}"
        let check = MeetingTemplatesPageLogic.validateSave(name: "Fixture", prompt: "", skeleton: skeleton)
        let first = try #require(check.skeletonDiagnostics.first)
        let notice = MeetingTemplatesPageLogic.validationNotice(for: first)
        #expect(notice.title == "Unknown placeholder {{owner}}")
        #expect(notice.actionTitle == "Remove line")
        #expect(notice.message.contains("Remove"))
        #expect(notice.message.contains("{{owner}}"))
        #expect(MeetingTemplatesPageLogic.removeLineTitle == "Remove line")
    }

    @Test("The offending line is marked with its exact line number and token")
    func validationMarksOffendingLine() throws {
        let skeleton = invalidSkeleton()
        let check = MeetingTemplatesPageLogic.validateSave(name: "Fixture", prompt: "", skeleton: skeleton)
        let first = try #require(check.skeletonDiagnostics.first)
        let info = try #require(MeetingTemplatesPageLogic.diagnosticLine(for: first, in: skeleton))
        #expect(info.line == 12)
        #expect(info.text == "{{owner}}")
        #expect(info.token == "{{owner}}")
        #expect(TranscriberLineNumberedEditorLogic.line(forCharacterOffset: first.range.lowerBound, in: skeleton) == 12)
        #expect(TranscriberLineNumberedEditorLogic.line(at: info.line, in: skeleton) == "{{owner}}")
        #expect(TranscriberLineNumberedEditorLogic.lineCount(in: skeleton) == 12)
        #expect(TranscriberLineNumberedEditorLogic.line(forCharacterOffset: 999, in: skeleton) == nil)
    }

    @Test("While a layout error remains Save is disabled and the footer offers Go to error with Return")
    func footerOffersGoToErrorWhileInvalid() {
        let skeleton = "# {{title}}\n{{owner}}"
        let check = MeetingTemplatesPageLogic.validateSave(name: "Fixture", prompt: "", skeleton: skeleton)
        #expect(!check.canSave)
        #expect(!check.skeletonDiagnostics.isEmpty)
        let action = MeetingTemplatesPageLogic.primaryAction(hasDraft: true, isNewDraft: false, isDirty: true,
                                                            starterSelected: false, hasLayoutErrors: true)
        #expect(action == .goToError)
        #expect(action?.title == "Go to error")
        #expect(MeetingTemplatesPageLogic.goToErrorTitle == "Go to error")
        #expect(MeetingTemplatesPageLogic.layoutErrorCount(1) == "1 layout error")
        #expect(MeetingTemplatesPageLogic.layoutErrorCount(2) == "2 layout errors")
        #expect(MeetingTemplatesPageLogic.barDetail(customCount: 2, starterCount: 6, layoutErrors: 1) == "1 layout error")
        #expect(MeetingTemplatesPageLogic.barDetail(customCount: 2, starterCount: 6, layoutErrors: 0) == "2 custom, 6 starters")
        #expect(MeetingTemplatesPageLogic.primaryAction(hasDraft: true, isNewDraft: false, isDirty: true,
                                                       starterSelected: false, hasLayoutErrors: false) == .save)
    }

    @Test("Remove line clears only the standalone offending line and preserves the rest of the draft")
    func removeLinePreservesDraft() throws {
        let skeleton = invalidSkeleton()
        let check = MeetingTemplatesPageLogic.validateSave(name: "Fixture", prompt: "Keep this prompt", skeleton: skeleton)
        let first = try #require(check.skeletonDiagnostics.first)
        let repaired = MeetingTemplatesPageLogic.removingOffendingLine(for: first, in: skeleton)
        #expect(!repaired.contains("{{owner}}"))
        #expect(repaired.contains("# {{title}}"))
        #expect(repaired.contains("Line 11"))
        #expect(repaired.hasSuffix("Line 11"))
        #expect(MeetingTemplateSkeletonValidator.validate(repaired).isEmpty)
        // Removing a token from a line that holds other content keeps that line's other text.
        let inline = "# {{owner}}"
        let inlineCheck = MeetingTemplatesPageLogic.validateSave(name: "Fixture", prompt: "", skeleton: inline)
        let inlineFirst = try #require(inlineCheck.skeletonDiagnostics.first)
        let inlineRepaired = MeetingTemplatesPageLogic.removingOffendingLine(for: inlineFirst, in: inline)
        #expect(!inlineRepaired.contains("{{owner}}"))
        #expect(inlineRepaired.contains("#"))
        // The diagnosed occurrence is removed, not an earlier copy inside an escaped literal.
        let duplicated = "# {{{{owner}}}} then {{owner}} and {{owner}}"
        let duplicatedCheck = MeetingTemplatesPageLogic.validateSave(name: "Fixture", prompt: "", skeleton: duplicated)
        let duplicatedFirst = try #require(duplicatedCheck.skeletonDiagnostics.first)
        let duplicatedRepaired = MeetingTemplatesPageLogic.removingOffendingLine(for: duplicatedFirst, in: duplicated)
        #expect(duplicatedRepaired == "# {{{{owner}}}} then  and {{owner}}")
        #expect(MeetingTemplateSkeletonValidator.validate(duplicatedRepaired).count == 1)
        // The draft values themselves are untouched by the pure repair helper.
        let draft = MeetingTemplatesPageLogic.Draft(id: "custom-1", name: "Fixture", prompt: "Keep this prompt",
                                                    icon: MeetingTemplates.customIconFallback,
                                                    skeleton: skeleton)
        #expect(draft.skeleton == skeleton)
        #expect(draft.prompt == "Keep this prompt")
    }

    @Test("The error selection maps character offsets to UTF-16 without splitting non-ASCII text")
    func errorSelectionUsesUTF16Offsets() throws {
        let skeleton = "📝 Café\n{{owner}}\nDone"
        let check = MeetingTemplatesPageLogic.validateSave(name: "Fixture", prompt: "", skeleton: skeleton)
        let first = try #require(check.skeletonDiagnostics.first)
        let range = MeetingTemplatesPageLogic.utf16SelectionRange(for: first.range, in: skeleton)
        #expect((skeleton as NSString).substring(with: range) == "{{owner}}")
        #expect(range.location == (skeleton as NSString).range(of: "{{owner}}").location)
        #expect(range.location != first.range.lowerBound)
        #expect(range.length == (("{{owner}}" as NSString).length))
    }

    @Test("Template list metadata sits below the name instead of squeezing the title")
    func listRowMetadataSitsBelowName() {
        #expect(MeetingTemplatesPageLogic.listMetadata(isDefault: true, hasLayout: true, isStarter: false)
                == "Default for new meetings")
        #expect(MeetingTemplatesPageLogic.listMetadata(isDefault: false, hasLayout: true, isStarter: false)
                == "Custom layout")
        #expect(MeetingTemplatesPageLogic.listMetadata(isDefault: false, hasLayout: false, isStarter: false)
                == "Instructions only")
        #expect(MeetingTemplatesPageLogic.listMetadata(isDefault: false, hasLayout: true, isStarter: true) == nil)
        #expect(MeetingTemplatesPageLogic.instructionsHelp(hasLayout: true).contains("Sent with every summary"))
    }

    @Test("Short instructions take less height than long instructions")
    func shortInstructionsTakeLessHeight() {
        let short = MeetingTemplatesPageLogic.instructionsMinHeight(text: "Short.")
        let long = MeetingTemplatesPageLogic.instructionsMinHeight(
            text: "One line.\nTwo lines.\n" + String(repeating: "word ", count: 120))
        #expect(short < long)
        #expect(short >= rem(64))
        #expect(long <= rem(130))
        #expect(MeetingTemplatesPageLogic.instructionsMinHeight(text: "   ") == rem(64))
    }

    @Test("Preview opens from the header switch without saving and preserves the draft")
    func previewOpensFromHeaderAndPreservesDraft() {
        #expect(MeetingTemplatesPageLogic.DetailMode.edit.title == "Edit")
        #expect(MeetingTemplatesPageLogic.DetailMode.preview.title == "Preview")
        let draft = MeetingTemplatesPageLogic.Draft(id: "custom-1", name: "Fixture", prompt: "Prompt",
                                                    icon: "doc.text", skeleton: "# {{title}}")
        let state = TemplatesPageRenderState(selection: "custom-1", draft: draft, detailMode: .preview)
        #expect(state.draft == draft)
        #expect(state.detailMode == .preview)
        #expect(state.showInstructionTail == false)
    }

    @Test("Preview renders the invented sample notes in reading type")
    func previewRendersReadingNotes() {
        let content = MeetingTemplatesPageLogic.sampleNotesContent(fixture: MeetingTemplateSkeleton.fixturePlanningSession)
        #expect(content.title == "Fixture Planning Session")
        #expect(content.date == "14 October 2026")
        #expect(content.attendees == ["Fixture Owner", "Fixture Reviewer"])
        #expect(content.attendeeLine == "Fixture Owner and Fixture Reviewer")
        #expect(!content.summary.isEmpty)
        #expect(content.decisions.count == 2)
        #expect(content.decisions[0].contains("Launch checklist approved"))
        #expect(content.actionItems.count == 2)
        #expect(content.actionItems[0].owner == "Fixture Owner")
        #expect(content.actionItems[0].due != nil)
        #expect(!content.actionItems[0].isChecked)
        #expect(!content.attendeeLine.isEmpty)
    }

    @Test("The exact model input stays behind the What is sent to the model disclosure")
    func modelInputStaysBehindDisclosure() {
        let draft = MeetingTemplatesPageLogic.Draft(id: "custom-1", name: "Fixture", prompt: "Follow this structure.",
                                                    icon: "doc.text", skeleton: "# {{title}}\n{{summary}}")
        let fixture = MeetingTemplateSkeleton.fixturePlanningSession
        let tail = MeetingTemplateSkeleton.instructionTail(prompt: draft.prompt, skeleton: draft.skeleton, fixture: fixture)
        #expect(tail.contains("Follow this structure."))
        #expect(tail.contains("Use this output skeleton exactly."))
        #expect(tail.contains("{{summary}}"))
        #expect(MeetingTemplateSkeleton.previewSampleNotice.contains("invented fixture"))
        #expect(TemplatesPageRenderState().showInstructionTail == false)
    }

    @Test("The narrow header keeps Back and the Edit and Preview switch on one row")
    @MainActor
    func narrowHeaderKeepsBackAndPreview() async throws {
        let library = SampleLibrary.preview { library in
            library.controller.updateConfig {
                $0.customMeetingTemplates = [SampleLibrary.structuredTemplate]
                $0.defaultMeetingTemplateID = SampleLibrary.structuredTemplateID
            }
        }
        defer { try? FileManager.default.removeItem(at: library.support) }
        let state = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID)
        let narrow = RenderedViewProbe(
            TemplatesPage(appState: library.controller.appState, controller: library.controller)
                .environment(\.templatesPageRenderState, state),
            width: 740, height: 900
        )
        await narrow.settle()
        defer { narrow.close() }
        let narrowText = narrow.strings.joined(separator: "\n")
        #expect(narrowText.contains("Back to templates"))
        #expect(narrowText.contains("Edit"))
        #expect(narrowText.contains("Preview"))
        #expect(narrowText.contains("Cancel"))
        #expect(narrowText.contains("Save"))

        let wide = RenderedViewProbe(
            TemplatesPage(appState: library.controller.appState, controller: library.controller)
                .environment(\.templatesPageRenderState, state),
            width: 1225, height: 800
        )
        await wide.settle()
        defer { wide.close() }
        let wideText = wide.strings.joined(separator: "\n")
        #expect(!wideText.contains("Back to templates"))
        #expect(wideText.contains("Edit"))
        #expect(wideText.contains("Preview"))
        #expect(wideText.contains("Cancel"))
        #expect(wideText.contains("Save"))
        #expect(MeetingTemplatesPageLogic.showsSingleColumn(width: 899))
        #expect(!MeetingTemplatesPageLogic.showsSingleColumn(width: 900))
    }

    @Test("Edit mode shows one Cancel, the action bar one with its Escape hint")
    @MainActor
    func editModeShowsOneCancel() async throws {
        let library = SampleLibrary.preview { library in
            library.controller.updateConfig {
                $0.customMeetingTemplates = [SampleLibrary.structuredTemplate]
                $0.defaultMeetingTemplateID = SampleLibrary.structuredTemplateID
            }
        }
        defer { try? FileManager.default.removeItem(at: library.support) }
        var draft = MeetingTemplatesPageLogic.Draft(template: SampleLibrary.structuredTemplate)
        draft.name += " edited"
        let state = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID, draft: draft)
        let probe = RenderedViewProbe(
            TemplatesPage(appState: library.controller.appState, controller: library.controller)
                .environment(\.templatesPageRenderState, state),
            width: 1225, height: 800
        )
        await probe.settle()
        defer { probe.close() }
        let cancels = probe.nodes.filter { ($0.label ?? "").contains("Cancel") }
        #expect(cancels.count == 1)
        #expect(cancels.first?.label?.contains("esc") == true)
        let cancel = try #require(cancels.first)
        #expect(cancel.press())
        await probe.settle(12)
        #expect(!probe.strings.joined(separator: "\n").contains("Unsaved changes"))
    }

    @Test("Escape discards a dirty draft before it leaves the narrow detail")
    func escapeOrderDiscardsBeforeLeaving() {
        #expect(TemplatesEscapeOrder.action(isDirty: true, narrowShowsDetail: true) == .discardDraft)
        #expect(TemplatesEscapeOrder.action(isDirty: true, narrowShowsDetail: false) == .discardDraft)
        #expect(TemplatesEscapeOrder.action(isDirty: false, narrowShowsDetail: true) == .leaveDetail)
        #expect(TemplatesEscapeOrder.action(isDirty: false, narrowShowsDetail: false) == .none)
    }

    @Test("Escape discards a dirty draft like the bar Cancel and clears the Unsaved changes marker")
    @MainActor
    func escapeDiscardsDirtyDraft() async throws {
        let library = SampleLibrary.preview { library in
            library.controller.updateConfig {
                $0.customMeetingTemplates = [SampleLibrary.structuredTemplate]
                $0.defaultMeetingTemplateID = SampleLibrary.structuredTemplateID
            }
        }
        defer { try? FileManager.default.removeItem(at: library.support) }
        var draft = MeetingTemplatesPageLogic.Draft()
        draft.name = "Fixture draft"
        let probe = RenderedViewProbe(
            TemplatesPage(appState: library.controller.appState, controller: library.controller)
                .environment(\.templatesPageRenderState, TemplatesPageRenderState(draft: draft)),
            width: 1225, height: 800
        )
        await probe.settle()
        defer { probe.close() }
        let before = probe.strings.joined(separator: "\n")
        #expect(before.contains("Unsaved changes"))
        #expect(before.contains("Not saved"))
        let escape = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [],
                                                   timestamp: 0, windowNumber: probe.window.windowNumber,
                                                   context: nil, characters: "\u{1b}",
                                                   charactersIgnoringModifiers: "\u{1b}", isARepeat: false,
                                                   keyCode: 53))
        NSApp.sendEvent(escape)
        await probe.settle(12)
        let after = probe.strings.joined(separator: "\n")
        #expect(!after.contains("Unsaved changes"))
        #expect(!after.contains("Not saved"))
        #expect(after.contains("Select a template or create one"))
    }

    @Test("Back restores focus to the selected list item")
    func backRestoresListFocus() {
        #expect(MeetingTemplatesPageLogic.focusAfterBack(selectedID: "custom-2", order: ["custom-1", "custom-2"]) == "custom-2")
        #expect(MeetingTemplatesPageLogic.focusAfterBack(selectedID: "gone", order: ["custom-1", "custom-2"]) == "custom-1")
        #expect(MeetingTemplatesPageLogic.focusAfterBack(selectedID: nil, order: ["custom-1"]) == "custom-1")
        #expect(MeetingTemplatesPageLogic.focusAfterBack(selectedID: nil, order: []) == nil)
    }

    @Test("Leaving a dirty narrow detail asks before discarding changes")
    @MainActor
    func backGuardsUnsavedChanges() async throws {
        let library = SampleLibrary.preview { library in
            library.controller.updateConfig {
                $0.customMeetingTemplates = [SampleLibrary.structuredTemplate]
                $0.defaultMeetingTemplateID = SampleLibrary.structuredTemplateID
            }
        }
        defer { try? FileManager.default.removeItem(at: library.support) }
        var draft = MeetingTemplatesPageLogic.Draft(template: SampleLibrary.structuredTemplate)
        draft.name += " edited"
        let state = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID, draft: draft)
        let probe = RenderedViewProbe(
            TemplatesPage(appState: library.controller.appState, controller: library.controller)
                .environment(\.templatesPageRenderState, state),
            width: 740, height: 900
        )
        await probe.settle()
        defer { probe.close() }
        let back = try #require(probe.node(label: "Back to templates"))
        #expect(back.press())
        await probe.settle(12)
        let alertText = probe.window.attachedSheet?.contentView.map(renderedText)?.joined(separator: "\n") ?? ""
        #expect(alertText.contains("Discard unsaved changes?") || probe.strings.joined(separator: "\n").contains("Discard unsaved changes?"))
        #expect(probe.strings.contains("Back to templates"))
    }

    @Test("Instructions-only templates name the sections the model can fill before conversion")
    func instructionsOnlyNamesFillableSectionsBeforeConversion() {
        #expect(MeetingTemplatesPageLogic.modelFilledTitles == ["Summary", "Action items", "Decisions"])
        let note = MeetingTemplatesPageLogic.headingHelperNote(headingCount: 6, withoutPlaceholder: 3)
        #expect(note.rest.contains("Summary, Action items, Decisions"))
        #expect(note.rest.contains("3 sections"))
        #expect(note.rest.contains("Keep instructions only"))
        let prompt = "## Fixture Summary\n### Action Items\n### Discussion Points\n### Decisions Made\n### Quotes"
        #expect(MeetingTemplatesPageLogic.promptHeadings(prompt).count > 0)
        #expect(MeetingTemplatesPageLogic.sectionsWithoutModelPlaceholder(prompt) >= 0)
    }

    @Test("Auto explains its fallback role once near Auto with one read-only cue")
    @MainActor
    func autoFallbackExplainedOnce() async throws {
        #expect(MeetingTemplatesPageLogic.starterRowFallbackCue(kind: .auto))
        #expect(!MeetingTemplatesPageLogic.starterRowFallbackCue(kind: .builtin))
        #expect(MeetingTemplatesPageLogic.starterDetailBadges(kind: .auto, isDefault: false, category: nil) == ["Starter"])
        #expect(!MeetingTemplatesPageLogic.autoNote.lead.isEmpty)
        #expect(!MeetingTemplatesPageLogic.startersNote.isEmpty)
        let library = SampleLibrary.preview()
        defer { try? FileManager.default.removeItem(at: library.support) }
        let auto = RenderedViewProbe(
            TemplatesPage(appState: library.controller.appState, controller: library.controller)
                .environment(\.templatesPageRenderState, TemplatesPageRenderState(selection: MeetingTemplates.autoID)),
            width: 1225, height: 800
        )
        await auto.settle()
        defer { auto.close() }
        let autoText = auto.strings.joined(separator: "\n")
        #expect(autoText.components(separatedBy: MeetingTemplatesPageLogic.autoNote.lead).count == 2)
        #expect(autoText.contains("does not choose a template for you"))
        let builtin = RenderedViewProbe(
            TemplatesPage(appState: library.controller.appState, controller: library.controller)
                .environment(\.templatesPageRenderState,
                             TemplatesPageRenderState(selection: MeetingTemplates.builtIns[0].id)),
            width: 1225, height: 800
        )
        await builtin.settle()
        defer { builtin.close() }
        let builtinText = builtin.strings.joined(separator: "\n")
        #expect(!builtinText.contains(MeetingTemplatesPageLogic.autoNote.lead))
    }

    @Test("Starter instructions read as reading text while the literal output layout keeps the code well")
    func starterUsesReadingText() {
        #expect(MeetingTemplatesPageLogic.starterChrome(for: .instructions) == .reading)
        #expect(MeetingTemplatesPageLogic.starterChrome(for: .layout) == .codeWell)
        #expect(MeetingTemplatesPageLogic.primaryAction(hasDraft: false, isNewDraft: false, isDirty: false,
                                                       starterSelected: true) == .duplicate)
        #expect(MeetingTemplatesPageLogic.PrimaryAction.duplicate.title == "Duplicate to edit")
    }

    @Test("The list column takes a quarter of a wide page between 270 and 320 points at every zoom")
    func listColumnShareOfThePage() {
        #expect(MeetingTemplatesPageLogic.listColumnWidth(pageWidth: 1028, scale: 1) == 270)
        #expect(MeetingTemplatesPageLogic.listColumnWidth(pageWidth: 1243, scale: 1) == 1243 * 0.24)
        #expect(MeetingTemplatesPageLogic.listColumnWidth(pageWidth: 2400, scale: 1) == 320)
        #expect(MeetingTemplatesPageLogic.listColumnWidth(pageWidth: 1028, scale: 2) == 540)
        #expect(TranscriberTheme.metrics.editorColumnMaxWidth == 760 * TranscriberTheme.zoom.factor)
    }
}
