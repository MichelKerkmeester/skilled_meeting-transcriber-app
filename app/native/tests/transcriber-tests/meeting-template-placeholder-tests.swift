// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Template Placeholder Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("Meeting template placeholders")
struct MeetingTemplatePlaceholderTests {

    @Test("Parser accepts registered placeholders and lowercase identifier names")
    func parserAcceptsRegisteredAndLowercaseNames() {
        let skeleton = "{{title}} {{date}} {{attendees}} {{summary}} {{action_items}} {{decisions}}"
        let result = MeetingTemplateSkeletonParser.parse(skeleton)
        #expect(result.diagnostics.isEmpty)
        #expect(result.tokens == [
            .placeholder(.title),
            .literal(" "),
            .placeholder(.date),
            .literal(" "),
            .placeholder(.attendees),
            .literal(" "),
            .placeholder(.summary),
            .literal(" "),
            .placeholder(.action_items),
            .literal(" "),
            .placeholder(.decisions),
        ])

        #expect(MeetingTemplateSkeletonParser.isValidName("title"))
        #expect(MeetingTemplateSkeletonParser.isValidName("action_items"))
        #expect(MeetingTemplateSkeletonParser.isValidName("summary2"))
        #expect(!MeetingTemplateSkeletonParser.isValidName("Summary"))
        #expect(!MeetingTemplateSkeletonParser.isValidName("2summary"))
        #expect(!MeetingTemplateSkeletonParser.isValidName(" title "))
        #expect(!MeetingTemplateSkeletonParser.isValidName(""))
        #expect(!MeetingTemplateSkeletonParser.isValidName("action-items"))

        let syntacticallyValid = MeetingTemplateSkeletonParser.parse("{{summary_2}}")
        #expect(syntacticallyValid.diagnostics.count == 1)
        #expect(syntacticallyValid.tokens.contains(.unknownPlaceholder("summary_2")))
    }

    @Test("Escaped braces render as literal braces and lone braces stay literal")
    func escapesAndLoneBracesStayLiteral() {
        let skeleton = "{{{{title}}}} and }}}} and {{{{ and { lone } and {{title}}"
        let parsed = MeetingTemplateSkeletonParser.parse(skeleton)
        #expect(parsed.diagnostics.isEmpty)
        #expect(parsed.tokens.contains(.placeholder(.title)))

        let context = MeetingTemplateFillContext(title: "Fixture Planning Session", date: "2026-10-14", attendees: ["Fixture Owner"])
        let rendered = MeetingTemplateSkeleton.renderAppPlaceholders(skeleton: "{{{{title}}}}/{{{{}}}}/{{title}}/{/}}", context: context)
        #expect(rendered == "{{title}}/{{}}/Fixture Planning Session/{/}}")
    }

    @Test("App placeholders fill from meeting context and use the documented empty phrases")
    func appPlaceholdersFillAndFallBack() {
        let skeleton = "# {{title}}\nDate: {{date}}\nAttendees: {{attendees}}\n{{summary}} {{action_items}} {{decisions}}"
        let filled = MeetingTemplateSkeleton.renderAppPlaceholders(
            skeleton: skeleton,
            context: MeetingTemplateFillContext(title: "Fixture Planning Session", date: "2026-10-14", attendees: ["Fixture Owner", "Fixture Reviewer"])
        )
        #expect(filled.hasPrefix("# Fixture Planning Session\nDate: 2026-10-14\nAttendees: Fixture Owner, Fixture Reviewer\n"))
        #expect(filled.contains("{{summary}}"))
        #expect(filled.contains("{{action_items}}"))
        #expect(filled.contains("{{decisions}}"))

        let empty = MeetingTemplateSkeleton.renderAppPlaceholders(
            skeleton: "{{title}}|{{date}}|{{attendees}}",
            context: MeetingTemplateFillContext()
        )
        #expect(empty == "Untitled meeting|Date not recorded|None noted.")

        let dateFormatted = MeetingTemplateFillContext(
            title: "Fixture Planning Session",
            startDate: Date(timeIntervalSince1970: 1_792_022_400),
            attendees: ["  Fixture Owner  ", " "],
            dateFormatter: { _ in "2026-10-14" }
        )
        #expect(dateFormatted.renderedDate == "2026-10-14")
        #expect(dateFormatted.renderedAttendees == "Fixture Owner")
        #expect(MeetingTemplateFillContext(title: "  ", date: " \n", attendees: []).renderedTitle == "Untitled meeting")
    }

    @Test("Model placeholders stay visible with a model legend in the instruction block")
    func modelPlaceholdersStayVisibleWithLegend() {
        let legend = MeetingTemplateSkeleton.modelLegendLines
        #expect(legend.count == 3)
        #expect(legend.contains { $0.hasPrefix("- {{summary}}:") })
        #expect(legend.contains { $0.hasPrefix("- {{action_items}}:") })
        #expect(legend.contains { $0.hasPrefix("- {{decisions}}:") })

        let block = MeetingTemplateSkeleton.instructionBlock(
            prompt: "Use a concise, factual tone.",
            skeleton: "# {{title}}\n{{summary}}\n{{action_items}}\n{{decisions}}",
            context: MeetingTemplateFillContext(title: "Fixture Planning Session", date: "2026-10-14", attendees: ["Fixture Owner"])
        )
        #expect(block.contains("Follow this note template exactly:\n\nUse a concise, factual tone."))
        #expect(block.contains(MeetingTemplateSkeleton.skeletonInstruction))
        #expect(block.contains("- {{summary}}: a concise 2 to 3 sentence overview"))
        #expect(block.contains("- {{action_items}}: markdown task list lines"))
        #expect(block.contains("- {{decisions}}: markdown bullet lines"))
        #expect(block.contains("Output skeleton:\n# Fixture Planning Session\n{{summary}}\n{{action_items}}\n{{decisions}}"))
        #expect(block.contains("Keep every heading, list marker and literal line in order"))
        #expect(block.range(of: "Follow this note template exactly:")!.lowerBound < block.range(of: MeetingTemplateSkeleton.skeletonInstruction)!.lowerBound)

        let skeletonOnly = MeetingTemplateSkeleton.instructionBlock(
            prompt: "",
            skeleton: "# {{title}}\n{{summary}}",
            context: MeetingTemplateFillContext(title: "Fixture Planning Session")
        )
        #expect(!skeletonOnly.contains("Follow this note template exactly:"))
        #expect(skeletonOnly.contains(MeetingTemplateSkeleton.skeletonInstruction))
    }

    @Test("Unknown, malformed, unclosed and over-limit skeletons fail validation")
    func validationReportsUnknownMalformedUnclosedAndTooLong() {
        let unknown = MeetingTemplateSkeletonValidator.validate("# {{owner}}")
        #expect(unknown.count == 1)
        #expect(unknown[0].isUnknownPlaceholder)
        #expect(unknown[0].token == "{{owner}}")
        #expect(unknown[0].message.contains("owner"))
        #expect(unknown[0].message.contains("Nearest allowed placeholder"))

        for malformedText in ["{{ title }}", "{{}}", "{{Title}}", "{{action-items}}"] {
            let diagnostics = MeetingTemplateSkeletonValidator.validate(malformedText)
            #expect(diagnostics.contains { $0.isMalformedPlaceholder }, "expected malformed for \(malformedText)")
            #expect(diagnostics.contains { $0.message.contains("Malformed placeholder") })
        }

        let unclosed = MeetingTemplateSkeletonValidator.validate("# {{title")
        #expect(unclosed.contains { $0.isUnclosedPlaceholder })
        #expect(unclosed.contains { $0.message.contains("Unclosed placeholder") })

        let overLimit = "{{title}}" + String(repeating: "a", count: MeetingTemplateSkeletonValidator.maximumByteLength)
        let tooLong = MeetingTemplateSkeletonValidator.validate(overLimit)
        #expect(tooLong.contains { $0.isTooLong })
        #expect(tooLong.contains { $0.message.contains("16 KB") })
        #expect(!MeetingTemplateSkeletonValidator.isValid(overLimit))

        #expect(MeetingTemplateSkeletonValidator.validate(nil).isEmpty)
        #expect(MeetingTemplateSkeletonValidator.validate("   \n").isEmpty)
        #expect(MeetingTemplateSkeletonValidator.normalized("  \n") == nil)
        #expect(MeetingTemplateSkeletonValidator.isValid("# {{title}}\n{{summary}}"))
        #expect(MeetingTemplateSkeletonValidator.validate("{{{{title}}}}").isEmpty)
    }

    @Test("Preview fills both invented fixtures deterministically")
    func previewFillsBothFixturesDeterministically() {
        let skeleton = "# {{title}}\nDate: {{date}}\nAttendees: {{attendees}}\n\n## Summary\n{{summary}}\n\n## Action Items\n{{action_items}}\n\n## Decisions\n{{decisions}}\n"

        let planning = MeetingTemplateSkeleton.preview(skeleton: skeleton, fixture: MeetingTemplateSkeleton.fixturePlanningSession)
        #expect(planning.contains("# Planning session"))
        #expect(planning.contains("Date: 2026-10-14"))
        #expect(planning.contains("Attendees: Nila Venn, Tomi Dax"))
        #expect(planning.contains("- [ ] Nila Venn: Review the launch checklist"))
        #expect(planning.contains("- Launch checklist approved (Nila Venn)"))
        #expect(!planning.contains("{{"))
        #expect(planning == MeetingTemplateSkeleton.preview(skeleton: skeleton, fixture: MeetingTemplateSkeleton.fixturePlanningSession))

        let customer = MeetingTemplateSkeleton.preview(skeleton: skeleton, fixture: MeetingTemplateSkeleton.fixtureCustomerCall)
        #expect(customer.contains("# Customer call"))
        #expect(customer.contains("Date: Date not recorded"))
        #expect(customer.contains("Attendees: Nila Venn, Oda Lund"))
        #expect(customer.contains("- [ ] Nila Venn: Send the follow-up summary"))
        #expect(customer.contains("- Keep the pilot plan unchanged (Oda Lund)"))
        #expect(!customer.contains("{{"))
        #expect(customer == MeetingTemplateSkeleton.preview(skeleton: skeleton, fixture: MeetingTemplateSkeleton.fixtureCustomerCall))

        #expect(MeetingTemplateSkeleton.fixtures.count == 2)
        // Guards words from the workshop in the operator's preview.
        for fixture in MeetingTemplateSkeleton.fixtures {
            let shown = [fixture.title, fixture.summary, fixture.actionItems, fixture.decisions] + fixture.attendees
            #expect(!shown.contains { $0.localizedCaseInsensitiveContains("fixture") })
        }
        #expect(MeetingTemplateSkeleton.fixtureCustomerCall.date == nil)

        let promptOnly = MeetingTemplateSnapshot(id: "custom-1", name: "Prompt Only", kind: .custom, prompt: "Just a prompt.")
        #expect(MeetingTemplateSkeleton.preview(template: promptOnly, fixture: MeetingTemplateSkeleton.fixturePlanningSession) == "Just a prompt.")
        let structured = MeetingTemplateSnapshot(
            id: "custom-2",
            name: "Structured",
            kind: .custom,
            prompt: "Prompt.",
            skeleton: "# {{title}}\n{{summary}}"
        )
        #expect(MeetingTemplateSkeleton.preview(template: structured, fixture: MeetingTemplateSkeleton.fixturePlanningSession).hasPrefix("# Planning session"))
    }

    @Test("Instruction tail shows the rendered skeleton block for a fixture")
    func instructionTailUsesFixtureValues() {
        let tail = MeetingTemplateSkeleton.instructionTail(
            prompt: "Prompt.",
            skeleton: "# {{title}}\n{{summary}}",
            fixture: MeetingTemplateSkeleton.fixturePlanningSession
        )
        #expect(tail.contains("Follow this note template exactly:\n\nPrompt."))
        #expect(tail.contains(MeetingTemplateSkeleton.skeletonInstruction))
        #expect(tail.contains("Output skeleton:\n# Planning session\n{{summary}}"))
        #expect(!tail.contains("{{title}}"))
        #expect(!tail.hasPrefix("\n"))
        #expect(!tail.hasSuffix("\n"))

        let promptOnly = MeetingTemplateSkeleton.instructionTail(
            prompt: "## Plain\n- Keep it short",
            skeleton: nil,
            fixture: MeetingTemplateSkeleton.fixturePlanningSession
        )
        #expect(promptOnly == "Follow this note template exactly:\n\n## Plain\n- Keep it short")
        #expect(!promptOnly.contains(MeetingTemplateSkeleton.skeletonInstruction))
        #expect(MeetingTemplateSkeleton.instructionTail(prompt: "  ", skeleton: " ", fixture: MeetingTemplateSkeleton.fixturePlanningSession).isEmpty)
    }
}
