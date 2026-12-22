// ───────────────────────────────────────────────────────────────
// MODULE: Notes Markdown Corpus Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberApp

@Suite("Notes Markdown corpus")
@MainActor
struct NotesMarkdownCorpusTests {
    struct Fixture {
        let id: String
        let category: String
        let source: String
    }

    private static let legacyEditorOutput = """
    # Summary
    The team agreed to ship the **Quillet beta** on Friday and to collect feedback for *two weeks*.
    - Ship the beta to the design partners first.
    - [ ] Avery drafts the release note.
    - [x] Jordan checks the dictionary import on a clean install.
    """

    private static let legacyBulletNotes = """
    # Decisions
    • Decision: ship today
    - [ ] Follow up with the partner list
    1) First written note
    2) Second written note
    """

    private static let rawTranscriptFallback = """
    ## Raw Transcript

    Recovered from live transcript checkpoints after the meeting did not finalize normally. This fallback may be incomplete and may not include final diarization or reconciliation.

    \(SampleLibrary.transcript)
    """

    private static let unmodeledConstructs = """
    Setext title
    ============

    | Col A | Col B |
    | --- | ---: |
    | one \\| pipe | two |

    <div class="raw">raw html</div>

    - outer
      - inner
        - deeper

    1. loose one

       loose continuation

    Inline with ![chart](https://example.com/a.png) and a hard break\\
    after.

    Escaped \\*asterisk\\* and pipe \\| end.

    ***
    ___
    - - -
    """

    private static let modeledEverything = """
    # Title
    ## Heading two
    ### Heading three
    Paragraph with **bold**, *italic*, ***both***, <u>underline</u>, ~~strike~~, `code`, [link](https://example.com), <span data-color="amber">amber</span> and <a id="b7"></a>anchor.

    - Bullet item

    - [ ] Open task @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
    - [x] Done task @owner(jordan-vale)

    1. First step
    2. Second step

    > Quote line
    > Second line

    > [!NOTE]
    > Callout body

    ---

    ```swift
    let beta = 1
    ```

    <details>
    <summary>Details</summary>

    Toggle body.
    </details>
    """

    private static let extensions = """
    The launch note will <span data-color="amber">ship on Friday</span> after review.

    <a id="b7"></a>Ship the beta to the design partners first.

    - [ ] Draft release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
    - [x] Confirm partner list @owner(jordan-vale) @due(2025-10-10) [08:56](#t=536)
    """

    private static func templateFixtures() -> [Fixture] {
        let promptOnlySnapshot = MeetingTemplateSnapshot(
            id: SampleLibrary.promptOnlyTemplate.id,
            name: SampleLibrary.promptOnlyTemplate.name,
            kind: .custom,
            prompt: SampleLibrary.promptOnlyTemplate.prompt,
            skeleton: SampleLibrary.promptOnlyTemplate.skeleton
        )
        let structuredSnapshot = MeetingTemplateSnapshot(
            id: SampleLibrary.structuredTemplate.id,
            name: SampleLibrary.structuredTemplate.name,
            kind: .custom,
            prompt: SampleLibrary.structuredTemplate.prompt,
            skeleton: SampleLibrary.structuredTemplate.skeleton
        )
        let headingSkeleton = MeetingTemplatesPageLogic.skeletonFromPromptHeadings(SampleLibrary.headedTemplatePrompt) ?? ""
        return [
            Fixture(id: "template.starterSkeleton", category: "template", source: MeetingTemplatesPageLogic.starterSkeleton()),
            Fixture(id: "template.skeletonFromPromptHeadings", category: "template", source: headingSkeleton),
            Fixture(id: "template.structuredSkeleton", category: "template", source: SampleLibrary.structuredTemplate.skeleton ?? ""),
            Fixture(id: "template.promptOnlyPreview.planning", category: "template",
                    source: MeetingTemplateSkeleton.preview(template: promptOnlySnapshot, fixture: MeetingTemplateSkeleton.fixturePlanningSession)),
            Fixture(id: "template.promptOnlyPreview.customer", category: "template",
                    source: MeetingTemplateSkeleton.preview(template: promptOnlySnapshot, fixture: MeetingTemplateSkeleton.fixtureCustomerCall)),
            Fixture(id: "template.structuredPreview.planning", category: "template",
                    source: MeetingTemplateSkeleton.preview(template: structuredSnapshot, fixture: MeetingTemplateSkeleton.fixturePlanningSession)),
            Fixture(id: "template.structuredPreview.customer", category: "template",
                    source: MeetingTemplateSkeleton.preview(template: structuredSnapshot, fixture: MeetingTemplateSkeleton.fixtureCustomerCall)),
            Fixture(id: "template.headedPrompt", category: "template", source: SampleLibrary.headedTemplatePrompt),
        ]
    }

    private static func allFixtures() -> [Fixture] {
        var fixtures: [Fixture] = [
            Fixture(id: "fixture.longNotes", category: "fixture", source: SampleLibrary.longNotes),
            Fixture(id: "fixture.fullMarkdownNotes", category: "fixture", source: SampleLibrary.fullMarkdownNotes),
            Fixture(id: "fixture.notes", category: "fixture", source: SampleLibrary.notes),
            Fixture(id: "fixture.empty", category: "fixture", source: ""),
            Fixture(id: "fixture.whitespaceOnly", category: "fixture", source: "\n\n   \n"),
            Fixture(id: "legacy.editorOutput", category: "legacy", source: legacyEditorOutput),
            Fixture(id: "legacy.bulletNotes", category: "legacy", source: legacyBulletNotes),
            Fixture(id: "fallback.rawTranscript", category: "fallback", source: rawTranscriptFallback),
            Fixture(id: "fallback.rawTranscriptMixed", category: "fallback", source: rawTranscriptFallback.replacingOccurrences(of: SampleLibrary.transcript, with: SampleLibrary.mixedTranscript)),
            Fixture(id: "lineEndings.longNotesCRLF", category: "lineEndings", source: SampleLibrary.longNotes.replacingOccurrences(of: "\n", with: "\r\n")),
            Fixture(id: "lineEndings.fullMarkdownCRLF", category: "lineEndings", source: SampleLibrary.fullMarkdownNotes.replacingOccurrences(of: "\n", with: "\r\n")),
            Fixture(id: "lineEndings.longNotesTrailingNewline", category: "lineEndings", source: SampleLibrary.longNotes + "\n"),
            Fixture(id: "lineEndings.fullMarkdownTrailingBlank", category: "lineEndings", source: SampleLibrary.fullMarkdownNotes + "\n\n"),
            Fixture(id: "lineEndings.notesCRLF", category: "lineEndings", source: SampleLibrary.notes.replacingOccurrences(of: "\n", with: "\r\n")),
            Fixture(id: "lineEndings.leadingBlankLines", category: "lineEndings", source: "\n\n" + SampleLibrary.notes),
            Fixture(id: "lineEndings.trailingSpacesBlank", category: "lineEndings", source: SampleLibrary.notes + "\n   \n"),
            Fixture(id: "unmodeled.constructs", category: "unmodeled", source: unmodeledConstructs),
            Fixture(id: "modeled.everything", category: "modeled", source: modeledEverything),
            Fixture(id: "extensions.colorAndAnchor", category: "extensions", source: extensions),
        ]
        fixtures += templateFixtures()
        return fixtures
    }

    private struct Measurement {
        var total = 0
        var passed = 0
        var failures: [String] = []
        var passRate: Double { total == 0 ? 1 : Double(passed) / Double(total) }
    }

    private static func measure(_ fixtures: [Fixture]) -> Measurement {
        var measurement = Measurement()
        for fixture in fixtures {
            measurement.total += 1
            let document = NotesBlockDocument.parse(fixture.source)
            let output = document.serialized()
            if output == fixture.source {
                measurement.passed += 1
            } else {
                measurement.failures.append("\(fixture.id) expected \(fixture.source.count) chars got \(output.count)")
            }
        }
        return measurement
    }

    @Test("Fixture notes round trip byte for byte")
    func roundTripsFixtureNotes() {
        let fixtures = Self.allFixtures().filter { ["fixture", "legacy", "lineEndings"].contains($0.category) }
        let measurement = Self.measure(fixtures)
        print("CORPUS_ROUNDTRIP_FIXTURES pass=\(measurement.passed) total=\(measurement.total)")
        #expect(measurement.failures.isEmpty, "\(measurement.failures.joined(separator: "; "))")
    }

    @Test("Template outputs round trip byte for byte")
    func roundTripsTemplateOutputs() {
        let fixtures = Self.allFixtures().filter { $0.category == "template" }
        let measurement = Self.measure(fixtures)
        print("CORPUS_ROUNDTRIP_TEMPLATES pass=\(measurement.passed) total=\(measurement.total)")
        #expect(measurement.failures.isEmpty, "\(measurement.failures.joined(separator: "; "))")
    }

    @Test("Raw transcript fallbacks round trip byte for byte")
    func roundTripsRawFallbacks() {
        let fixtures = Self.allFixtures().filter { $0.category == "fallback" }
        let measurement = Self.measure(fixtures)
        print("CORPUS_ROUNDTRIP_FALLBACKS pass=\(measurement.passed) total=\(measurement.total)")
        #expect(measurement.failures.isEmpty, "\(measurement.failures.joined(separator: "; "))")
    }

    @Test("Whole corpus round trip pass rate is measured")
    func wholeCorpusRoundTrip() {
        let fixtures = Self.allFixtures()
        let measurement = Self.measure(fixtures)
        let rate = String(format: "%.1f", measurement.passRate * 100)
        print("CORPUS_ROUNDTRIP_ALL pass=\(measurement.passed) total=\(measurement.total) rate=\(rate)%")
        #expect(measurement.passed == measurement.total, "failures: \(measurement.failures.joined(separator: "; "))")
    }

    @Test("Unknown blocks and unmodeled constructs round trip byte for byte")
    func unknownBlocksRoundTripByteForByte() {
        let source = Self.allFixtures().first { $0.id == "unmodeled.constructs" }!.source
        let document = NotesBlockDocument.parse(source)
        #expect(document.serialized() == source)
        #expect(document.blocks.contains { if case .opaque(.setextHeading) = $0.kind { return true }; return false })
        #expect(document.blocks.contains { if case .opaque(.table) = $0.kind { return true }; return false })
        #expect(document.blocks.contains { if case .opaque(.rawHTML) = $0.kind { return true }; return false })
        #expect(document.blocks.contains { if case .opaque(.nestedList) = $0.kind { return true }; return false })
        #expect(document.blocks.contains { if case .opaque(.looseList) = $0.kind { return true }; return false })
        #expect(document.blocks.contains { if case .opaque(.thematicBreak) = $0.kind { return true }; return false })
        #expect(document.blocks.contains { if case .opaque(.unmodeledInline) = $0.kind { return true }; return false })
    }

    @Test("Every mapped block and mark parses and renders canonically")
    func blocksAndMarksMapToCanonicalMarkdown() throws {
        let source = Self.allFixtures().first { $0.id == "modeled.everything" }!.source
        let document = NotesBlockDocument.parse(source)
        #expect(document.serialized() == source)
        #expect(document.canonicalRendered() == source, "canonical render differed: \(document.canonicalRendered().debugDescription)")

        #expect(document.blocks.contains { $0.kind == .heading(level: 1) })
        #expect(document.blocks.contains { $0.kind == .heading(level: 2) })
        #expect(document.blocks.contains { $0.kind == .heading(level: 3) })
        #expect(document.blocks.contains { if case .heading(let level) = $0.kind { return level > 3 }; return false } == false)
        #expect(document.blocks.contains { $0.kind == .paragraph })
        #expect(document.blocks.contains { $0.kind == .bulletedList })
        #expect(document.blocks.contains { $0.kind == .numberedList })
        #expect(document.blocks.contains { $0.kind == .task })
        #expect(document.blocks.contains { $0.kind == .quote })
        #expect(document.blocks.contains { $0.kind == .callout })
        #expect(document.blocks.contains { $0.kind == .divider })
        #expect(document.blocks.contains { $0.kind == .codeBlock })
        #expect(document.blocks.contains { $0.kind == .toggle })

        let paragraph = try #require(document.blocks.first { $0.kind == .paragraph })
        let inline = try #require(paragraph.inline)
        let runs = inline.runs
        #expect(runs.contains { $0.text == "bold" && $0.styles.contains(.bold) })
        #expect(runs.contains { $0.text == "italic" && $0.styles.contains(.italic) })
        #expect(runs.contains { $0.text == "both" && $0.styles.contains(.bold) && $0.styles.contains(.italic) })
        #expect(runs.contains { $0.text == "underline" && $0.styles.contains(.underline) })
        #expect(runs.contains { $0.text == "strike" && $0.styles.contains(.strikethrough) })
        #expect(runs.contains { $0.text == "code" && $0.styles.contains(.inlineCode) })
        #expect(runs.contains { $0.text == "link" && $0.link == "https://example.com" })
        #expect(runs.contains { $0.text == "amber" && $0.color == "amber" })
        #expect(inline.anchors.contains { $0.id == "b7" })

        let tasks = document.taskItems()
        #expect(tasks.count == 2)
        #expect(tasks[0].ownerSlug == "avery-quinn")
        #expect(tasks[0].dueDate == "2025-10-09")
        #expect(tasks[0].timestamp?.seconds == 521)
        #expect(tasks[0].timestamp?.display == "08:41")
        #expect(tasks[1].isChecked)
        #expect(tasks[1].ownerSlug == "jordan-vale")

        let callout = try #require(document.blocks.first { $0.kind == .callout })
        #expect(callout.calloutKind == "NOTE")
        #expect(callout.text == "Callout body")

        let code = try #require(document.blocks.first { $0.kind == .codeBlock })
        #expect(code.code?.fence == "```")
        #expect(code.code?.info == "swift")
        #expect(code.code?.bodyText == "let beta = 1")

        let toggle = try #require(document.blocks.first { $0.kind == .toggle })
        #expect(toggle.toggle?.summary == "Details")
        #expect(toggle.toggle?.body == "Toggle body.")
    }

    @Test("Edits change only the edited slice and stay idempotent")
    func editsChangeOnlyEditedSlice() throws {
        let source = SampleLibrary.longNotes
        let document = NotesBlockDocument.parse(source)
        let taskIndex = try #require(document.blocks.firstIndex { if case .task = $0.kind { return true }; return false })
        let taskBlock = document.blocks[taskIndex]
        let updated = NotesBlockInteractions.togglingTask(in: document, blockID: taskBlock.id)
        let serialized = updated.serialized()
        #expect(serialized == source.replacingOccurrences(of: "- [ ] Avery drafts the release note.", with: "- [x] Avery drafts the release note."))
        for index in document.blocks.indices where index != taskIndex {
            #expect(updated.blocks[index].source == document.blocks[index].source)
        }
        #expect(taskBlock.source.hasPrefix("- [ ] "))
        #expect(updated.blocks[taskIndex].serializedSource(lineEnding: document.lineEnding).hasPrefix("- [x] "))
        #expect(NotesBlockDocument.parse(serialized).serialized() == serialized)
    }

    @Test("Color span and block anchor extensions round trip")
    func extensionsRoundTrip() throws {
        let source = Self.allFixtures().first { $0.id == "extensions.colorAndAnchor" }!.source
        let document = NotesBlockDocument.parse(source)
        #expect(document.serialized() == source)
        #expect(document.canonicalRendered() == source)
        let coloredParagraph = try #require(document.blocks.first { $0.inline?.runs.contains { $0.color == "amber" } == true })
        #expect(coloredParagraph.inline?.runs.contains { $0.text == "ship on Friday" && $0.color == "amber" } == true)
        let anchorParagraph = try #require(document.blocks.first { $0.inline?.anchors.contains { $0.id == "b7" } == true })
        #expect(anchorParagraph.inline?.anchors.first?.id == "b7")
        #expect(NotesBlockInteractions.existingAnchorIDs(in: document) == ["b7"])

        let added = NotesBlockInteractions.addingBlockAnchor(in: document, blockID: coloredParagraph.id)
        #expect(added.anchorID == "b8")
        #expect(added.document.serialized().contains("<a id=\"b8\"></a>The launch note will <span data-color=\"amber\">ship on Friday</span> after review."))
    }

    @Test("Corpus reports modeled canonical coverage and opaque reasons")
    func corpusCoverageReport() {
        let fixtures = Self.allFixtures()
        var modeledTotal = 0
        var modeledExact = 0
        var modeledMismatches: [String] = []
        var opaqueCounts: [String: Int] = [:]
        var blockTotal = 0
        for fixture in fixtures {
            let document = NotesBlockDocument.parse(fixture.source)
            for block in document.blocks {
                blockTotal += 1
                if block.kind.isModeled {
                    modeledTotal += 1
                    if block.canonicalRenderedSource(lineEnding: document.lineEnding) == block.source {
                        modeledExact += 1
                    } else {
                        modeledMismatches.append("\(fixture.id):\(block.kind.identifier)")
                    }
                } else if case .opaque(let reason) = block.kind {
                    opaqueCounts[reason.rawValue, default: 0] += 1
                }
            }
        }
        let rate = modeledTotal == 0 ? 100 : Int((Double(modeledExact) / Double(modeledTotal) * 100).rounded())
        print("CORPUS_MODELED_CANONICAL exact=\(modeledExact) total=\(modeledTotal) rate=\(rate)% blocks_total=\(blockTotal) opaque=\(opaqueCounts.sorted { $0.key < $1.key }.map { "\($0.key):\($0.value)" }.joined(separator: ","))")
        #expect(modeledMismatches.isEmpty, "\(modeledMismatches.joined(separator: ", "))")
    }
}
