// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Templates Page Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import MuesliCore
@testable import MuesliNativeApp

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
        let restored = SidebarOrder.tabs(from: "meetingChat,timeTurner,dictations,vidshots,meetings,dictionary")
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

    @Test("Save and Cancel show only for a changed or new draft")
    func editorActionsFollowDirtyState() {
        let clean = MeetingTemplatesPageLogic.editorActions(isDirty: false, isNew: false)
        #expect(!clean.showsSave)
        #expect(!clean.showsCancel)
        let dirty = MeetingTemplatesPageLogic.editorActions(isDirty: true, isNew: false)
        #expect(dirty.showsSave)
        #expect(dirty.showsCancel)
        let untouchedNew = MeetingTemplatesPageLogic.editorActions(isDirty: false, isNew: true)
        #expect(!untouchedNew.showsSave)
        #expect(untouchedNew.showsCancel)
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
