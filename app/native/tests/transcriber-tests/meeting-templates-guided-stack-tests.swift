// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Templates Guided Stack Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("Templates page guided stack")
struct MeetingTemplatesGuidedStackTests {
    /// An instruction-only prompt in the shape of the operator's own: one level-two heading,
    /// then level-three headings, and a fenced example whose heading is not a section.
    static let headedPrompt = """
    Use this structure exactly:

    ## Meeting Summary
    A short overview.

    ### In Short
    - bullets

    ### Action Items
    - [ ] tasks

    ### Discussion Points
    - topics

    ### Decisions Made
    - calls

    ```
    ## Not a section
    ```

    ### Notable Quotes
    - quotes

    ### Meeting Feedback
    - notes
    """

    @Test("Custom templates come first, then the starters")
    func customFirstOrder() {
        let starters = [MeetingTemplates.autoID] + MeetingTemplates.builtIns.map(\.id)
        let order = MeetingTemplatesPageLogic.listOrder(customIDs: ["custom-a", "custom-b"], starterIDs: starters)
        #expect(Array(order.prefix(2)) == ["custom-a", "custom-b"])
        #expect(order[2] == MeetingTemplates.autoID)
        #expect(order.count == starters.count + 2)
        #expect(MeetingTemplatesPageLogic.listOrder(customIDs: [], starterIDs: starters) == starters)
    }

    @Test("Up and Down follow the screen order across the two sections")
    func keyboardFollowsScreenOrder() {
        let starters = [MeetingTemplates.autoID] + MeetingTemplates.builtIns.map(\.id)
        let order = MeetingTemplatesPageLogic.listOrder(customIDs: ["custom-a", "custom-b"], starterIDs: starters)
        // Down from the last custom template lands on Auto, the first starter.
        #expect(TranscriberListSelection.moved("custom-b", in: order, by: 1) == MeetingTemplates.autoID)
        // Up from Auto goes back to the last custom template.
        #expect(TranscriberListSelection.moved(MeetingTemplates.autoID, in: order, by: -1) == "custom-b")
        // With nothing selected, Down picks the first custom template.
        #expect(TranscriberListSelection.moved(nil, in: order, by: 1) == "custom-a")
        // At the ends the selection stays.
        #expect(TranscriberListSelection.moved("custom-a", in: order, by: -1) == "custom-a")
        #expect(TranscriberListSelection.moved(starters.last, in: order, by: 1) == starters.last)
    }

    @Test("Deleting the last custom template hands the selection to the one before, or to Auto")
    func reconciliationWithCustomFirst() {
        let starters = [MeetingTemplates.autoID] + MeetingTemplates.builtIns.map(\.id)
        #expect(MeetingTemplatesPageLogic.reconciledSelection(
            selectedID: "custom-b", previousOrder: ["custom-a", "custom-b"], newOrder: ["custom-a"], starterIDs: starters
        ) == "custom-a")
        #expect(MeetingTemplatesPageLogic.reconciledSelection(
            selectedID: "custom-a", previousOrder: ["custom-a"], newOrder: [], starterIDs: starters
        ) == MeetingTemplates.autoID)
    }

    @Test("The heading reader takes level-two and level-three headings and skips fenced examples")
    func headingsAtBothLevels() {
        let headings = MeetingTemplatesPageLogic.promptHeadings(Self.headedPrompt)
        #expect(headings.map(\.title) == [
            "Meeting Summary", "In Short", "Action Items", "Discussion Points",
            "Decisions Made", "Notable Quotes", "Meeting Feedback",
        ])
        #expect(headings.map(\.level) == [2, 3, 3, 3, 3, 3, 3])
        #expect(MeetingTemplatesPageLogic.promptHeadings("# Title only\n#### Too deep\nNo headings").isEmpty)
        #expect(MeetingTemplatesPageLogic.promptHeadings("##NoSpace\n###   \n").isEmpty)
        #expect(MeetingTemplatesPageLogic.promptHeadings("## One\r\n### Two\r\n").map(\.title) == ["One", "Two"])
    }

    @Test("Create layout from headings keeps each level and fills only the three model sections")
    func layoutFromBothLevels() throws {
        let layout = try #require(MeetingTemplatesPageLogic.skeletonFromPromptHeadings(Self.headedPrompt))
        #expect(layout.hasPrefix("# {{title}}\n\nDate: {{date}}\nAttendees: {{attendees}}\n"))
        #expect(layout.contains("## Meeting Summary\n{{summary}}"))
        #expect(layout.contains("### In Short\n\n### Action Items\n{{action_items}}"))
        #expect(layout.contains("### Decisions Made\n{{decisions}}"))
        #expect(layout.contains("### Meeting Feedback\n"))
        #expect(!layout.contains("Not a section"))
        #expect(MeetingTemplateSkeletonValidator.isValid(layout))
        // Before the fix only level-two headings counted, so this prompt gave one section.
        #expect(MeetingTemplatesPageLogic.promptHeadingOutline(Self.headedPrompt).count == 7)
    }

    @Test("The helper counts the sections a layout would leave without generated content")
    func sectionsWithoutPlaceholder() {
        #expect(MeetingTemplatesPageLogic.sectionsWithoutModelPlaceholder(Self.headedPrompt) == 4)
        #expect(MeetingTemplatesPageLogic.sectionsWithoutModelPlaceholder("## Summary\n## Action items\n## Decisions") == 0)
        #expect(MeetingTemplatesPageLogic.sectionsWithoutModelPlaceholder("No headings") == 0)
        #expect(MeetingTemplatesPageLogic.modelPlaceholder(forHeading: "Overview") == .summary)
        #expect(MeetingTemplatesPageLogic.modelPlaceholder(forHeading: "Next actions") == .action_items)
        #expect(MeetingTemplatesPageLogic.modelPlaceholder(forHeading: "Notable Quotes") == nil)
    }

    @Test("The helper note states the count and the limit in agreeing words")
    func helperNoteWords() {
        let many = MeetingTemplatesPageLogic.headingHelperNote(headingCount: 7, withoutPlaceholder: 4)
        #expect(many.lead == "Your instructions contain 7 headings.")
        #expect(many.rest.contains("copies them here."))
        #expect(many.rest.contains("so the other 4 sections would keep the text you write under them."))
        let one = MeetingTemplatesPageLogic.headingHelperNote(headingCount: 2, withoutPlaceholder: 1)
        #expect(one.rest.contains("so the other section would keep the text you write under it."))
        let all = MeetingTemplatesPageLogic.headingHelperNote(headingCount: 1, withoutPlaceholder: 1)
        #expect(all.lead == "Your instructions contain 1 heading.")
        #expect(all.rest.contains("so 1 section would keep"))
        let none = MeetingTemplatesPageLogic.headingHelperNote(headingCount: 3, withoutPlaceholder: 0)
        #expect(none.rest.hasSuffix("Each one gets a placeholder the model fills."))
    }

    @Test("The editor label, default switch and leave guard say what holds now")
    func editorAndLeaveCopy() {
        #expect(MeetingTemplatesPageLogic.editorKindLabel(isNew: false) == "Custom template")
        #expect(MeetingTemplatesPageLogic.editorKindLabel(isNew: true) == "New template")
        #expect(MeetingTemplatesPageLogic.defaultSwitchHelp == "Existing meeting notes stay as they are.")
        #expect(MeetingTemplatesPageLogic.leavePrompt(destination: "Weekly recap")
            == "Discard your changes to open Weekly recap.")
        #expect(MeetingTemplatesPageLogic.leavePrompt(destination: nil) == "Discard your changes to continue.")
    }

    @Test("A placeholder goes in at the remembered caret and the caret lands after it")
    func placeholderAtRememberedCaret() {
        let layout = "## Summary\n\n## Decisions"
        let inserted = MeetingTemplatesPageLogic.insertingPlaceholder("{{summary}}", into: layout,
                                                                      at: NSRange(location: 11, length: 0))
        #expect(inserted?.text == "## Summary\n{{summary}}\n## Decisions")
        #expect(inserted?.caret == 22)
        let replaced = MeetingTemplatesPageLogic.insertingPlaceholder("{{date}}", into: "Date: X",
                                                                      at: NSRange(location: 6, length: 1))
        #expect(replaced?.text == "Date: {{date}}")
        #expect(MeetingTemplatesPageLogic.insertingPlaceholder("{{date}}", into: "short",
                                                               at: NSRange(location: 40, length: 0)) == nil)
    }

    @Test("The help lines follow whether a layout is set")
    func helpFollowsLayout() {
        #expect(MeetingTemplatesPageLogic.instructionsHelp(hasLayout: false).contains("Write the sections you want"))
        #expect(MeetingTemplatesPageLogic.instructionsHelp(hasLayout: true).contains("The layout below decides the headings."))
        #expect(MeetingTemplatesPageLogic.layoutHelp(hasLayout: false).hasSuffix(MeetingTemplatesPageLogic.layoutRule))
        #expect(MeetingTemplatesPageLogic.layoutHelp(hasLayout: true).hasPrefix("The model keeps these headings"))
        #expect(MeetingTemplatesPageLogic.outlineIntro(sectionCount: 0).contains("the model decides the layout"))
        #expect(MeetingTemplatesPageLogic.outlineIntro(sectionCount: 3).hasSuffix("the sections the model is asked for:"))
        #expect(MeetingTemplatesPageLogic.autoNote.rest.contains("It does not choose a template for you."))
        #expect(MeetingTemplatesPageLogic.starterNote.rest.contains("will not pick up later changes"))
    }

    @Test("The chip groups split the placeholders by who fills them")
    func chipGroups() {
        #expect(MeetingTemplatePlaceholder.appFilled.map(\.token) == ["{{title}}", "{{date}}", "{{attendees}}"])
        #expect(MeetingTemplatePlaceholder.modelFilled.map(\.token) == ["{{summary}}", "{{action_items}}", "{{decisions}}"])
        #expect(Set(MeetingTemplatePlaceholder.appFilled + MeetingTemplatePlaceholder.modelFilled)
            == Set(MeetingTemplatePlaceholder.allCases))
        // Without the caret a chip goes on its own line at the end.
        #expect(MeetingTemplatesPageLogic.appendingPlaceholder("{{date}}", to: "## Notes") == "## Notes\n{{date}}")
    }
}
