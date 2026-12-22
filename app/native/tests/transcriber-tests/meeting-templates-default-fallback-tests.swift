// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Templates Default Fallback Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("Meeting template default fallback")
struct MeetingTemplatesDefaultFallbackTests {

    private func makeCustom(id: String, name: String) -> CustomMeetingTemplate {
        CustomMeetingTemplate(id: id, name: name, prompt: "Body for \(name)", icon: "square.and.pencil")
    }

    @Test("falls back to configured default when no id provided")
    func fallsBackToConfiguredDefaultWhenNoIDProvided() {
        let resolved = MeetingTemplates.resolveDefinition(
            id: nil,
            customTemplates: [makeCustom(id: "custom-1", name: "My Notes")],
            defaultTemplateID: "custom-1"
        )
        #expect(resolved.id == "custom-1")
    }

    @Test("explicit id beats configured default")
    func explicitIDBeatsConfiguredDefault() {
        let resolved = MeetingTemplates.resolveDefinition(
            id: "one-to-one",
            customTemplates: [makeCustom(id: "custom-1", name: "My Notes")],
            defaultTemplateID: "custom-1"
        )
        #expect(resolved.id == "one-to-one")
    }

    @Test("bare auto id defers to configured default")
    func bareAutoIDDefersToConfiguredDefault() {
        let resolved = MeetingTemplates.resolveDefinition(
            id: MeetingTemplates.autoID,
            customTemplates: [makeCustom(id: "custom-1", name: "My Notes")],
            defaultTemplateID: "custom-1"
        )
        #expect(resolved.id == "custom-1")
    }

    @Test("invalid default degrades to Auto")
    func invalidDefaultDegradesToAuto() {
        let resolved = MeetingTemplates.resolveDefinition(
            id: nil,
            customTemplates: [],
            defaultTemplateID: "does-not-exist"
        )
        #expect(resolved.id == MeetingTemplates.autoID)
    }

    @Test("nil default preserves Auto behaviour")
    func nilDefaultPreservesAutoBehaviour() {
        let resolved = MeetingTemplates.resolveDefinition(
            id: nil,
            customTemplates: [],
            defaultTemplateID: nil
        )
        #expect(resolved.id == MeetingTemplates.autoID)
    }

    private func makeMeeting(
        selectedTemplateID: String? = nil,
        selectedTemplateName: String? = nil,
        selectedTemplateKind: MeetingTemplateKind? = nil,
        selectedTemplatePrompt: String? = nil,
        selectedTemplateSkeleton: String? = nil
    ) -> MeetingRecord {
        MeetingRecord(
            id: 1,
            title: "Design sync",
            startTime: "2026-07-01T10:00:00Z",
            durationSeconds: 60,
            rawTranscript: "hello",
            formattedNotes: "",
            wordCount: 1,
            folderID: nil,
            selectedTemplateID: selectedTemplateID,
            selectedTemplateName: selectedTemplateName,
            selectedTemplateKind: selectedTemplateKind,
            selectedTemplatePrompt: selectedTemplatePrompt,
            selectedTemplateSkeleton: selectedTemplateSkeleton
        )
    }

    @Test("legacy meeting with no template fields uses configured default")
    func legacyMeetingUsesConfiguredDefault() {
        let snapshot = MeetingTemplates.snapshot(
            for: makeMeeting(),
            customTemplates: [makeCustom(id: "custom-1", name: "My Notes")],
            defaultTemplateID: "custom-1"
        )
        #expect(snapshot.id == "custom-1")
    }

    @Test("partial record with stored id beats configured default")
    func partialRecordWithStoredIDBeatsDefault() {
        let snapshot = MeetingTemplates.snapshot(
            for: makeMeeting(selectedTemplateID: "one-to-one"),
            customTemplates: [makeCustom(id: "custom-1", name: "My Notes")],
            defaultTemplateID: "custom-1"
        )
        #expect(snapshot.id == "one-to-one")
    }

    @Test("fully stamped Auto snapshot ignores configured default")
    func fullyStampedAutoSnapshotIgnoresDefault() {
        let storedName = "Stored Auto"
        let storedPrompt = "Stored prompt"
        let snapshot = MeetingTemplates.snapshot(
            for: makeMeeting(
                selectedTemplateID: MeetingTemplates.autoID,
                selectedTemplateName: storedName,
                selectedTemplateKind: .auto,
                selectedTemplatePrompt: storedPrompt
            ),
            customTemplates: [makeCustom(id: "custom-1", name: "My Notes")],
            defaultTemplateID: "custom-1"
        )
        #expect(snapshot.id == MeetingTemplates.autoID)
        #expect(snapshot.name == storedName)
        #expect(snapshot.kind == .auto)
        #expect(snapshot.prompt == storedPrompt)
    }

    @Test("stored prompt survives a missing name")
    func storedPromptSurvivesMissingName() {
        let storedPrompt = "Stored body"
        let meeting = makeMeeting(
            selectedTemplateID: "custom-1",
            selectedTemplateKind: .custom,
            selectedTemplatePrompt: storedPrompt
        )

        let kept = MeetingTemplates.snapshot(
            for: meeting,
            customTemplates: [makeCustom(id: "custom-1", name: "My Notes")],
            defaultTemplateID: nil
        )
        #expect(kept.prompt == storedPrompt)
        #expect(kept.id == "custom-1")
        #expect(kept.name == "My Notes")
        #expect(kept.kind == .custom)

        let deleted = MeetingTemplates.snapshot(
            for: meeting,
            customTemplates: [],
            defaultTemplateID: nil
        )
        #expect(deleted.prompt == storedPrompt)
        #expect(deleted.id == "custom-1")
        #expect(deleted.name == "Saved template")
    }

    @Test("Built-in starter skeletons validate and Auto stays prompt-only")
    func builtInStartersCarrySkeletons() {
        #expect(MeetingTemplates.auto.skeleton == nil)
        #expect(MeetingTemplates.builtIns.count == 5)
        for template in MeetingTemplates.builtIns {
            #expect(template.skeleton != nil, "missing skeleton for \(template.id)")
            #expect(MeetingTemplateSkeletonValidator.isValid(template.skeleton))
            #expect(template.snapshot.skeleton == template.skeleton)
        }
        let custom = CustomMeetingTemplate(
            id: "custom-structured",
            name: "Structured",
            prompt: "Prompt",
            icon: "calendar",
            skeleton: "# {{title}}\n{{summary}}"
        )
        let definition = MeetingTemplates.customDefinition(from: custom)
        #expect(definition.skeleton == "# {{title}}\n{{summary}}")
        #expect(definition.snapshot.skeleton == "# {{title}}\n{{summary}}")
    }

    @Test("Stored snapshot carries skeleton and old rows without one stay prompt-only")
    func storedSnapshotCarriesSkeleton() {
        let skeleton = "# {{title}}\n{{summary}}"
        let stored = MeetingTemplates.snapshot(
            for: makeMeeting(
                selectedTemplateID: "custom-structured",
                selectedTemplateName: "Structured",
                selectedTemplateKind: .custom,
                selectedTemplatePrompt: "Stored prompt",
                selectedTemplateSkeleton: skeleton
            ),
            customTemplates: [],
            defaultTemplateID: nil
        )
        #expect(stored.skeleton == skeleton)
        #expect(stored.prompt == "Stored prompt")

        let oldRow = MeetingTemplates.snapshot(
            for: makeMeeting(
                selectedTemplateID: "custom-structured",
                selectedTemplateName: "Structured",
                selectedTemplateKind: .custom,
                selectedTemplatePrompt: "Old stored prompt"
            ),
            customTemplates: [makeCustom(id: "custom-structured", name: "Structured")],
            defaultTemplateID: nil
        )
        #expect(oldRow.skeleton == nil)
        #expect(oldRow.prompt == "Old stored prompt")

        let resolved = MeetingTemplates.resolveSnapshot(
            id: "one-to-one",
            customTemplates: []
        )
        #expect(resolved.skeleton != nil)
        #expect(MeetingTemplateSkeletonValidator.isValid(resolved.skeleton))
    }

    @Test("Duplicate naming gives every copy a unique name")
    func duplicateNaming() {
        let first = MeetingTemplatesPageLogic.duplicatedName(for: "Fixture Follow-up", existingNames: [])
        #expect(first == "Fixture Follow-up Copy")
        let second = MeetingTemplatesPageLogic.duplicatedName(
            for: "Fixture Follow-up",
            existingNames: ["Fixture Follow-up Copy"]
        )
        #expect(second == "Fixture Follow-up Copy 2")
        let third = MeetingTemplatesPageLogic.duplicatedName(
            for: "Fixture Follow-up",
            existingNames: ["fixture follow-up copy", "Fixture Follow-up Copy 2"]
        )
        #expect(third == "Fixture Follow-up Copy 3")
    }

    @Test("Reorder moves stay within bounds and preserve the order")
    func reorderMoves() {
        let items = ["first", "second", "third"]
        #expect(MeetingTemplatesPageLogic.destinationIndex(from: 0, direction: .up, count: 3) == nil)
        #expect(MeetingTemplatesPageLogic.destinationIndex(from: 2, direction: .down, count: 3) == nil)
        #expect(MeetingTemplatesPageLogic.destinationIndex(from: 0, direction: .down, count: 3) == 1)
        #expect(MeetingTemplatesPageLogic.destinationIndex(from: 2, direction: .up, count: 3) == 1)
        #expect(MeetingTemplatesPageLogic.moved(items, at: 0, direction: .down) == ["second", "first", "third"])
        #expect(MeetingTemplatesPageLogic.moved(items, at: 2, direction: .up) == ["first", "third", "second"])
        #expect(MeetingTemplatesPageLogic.moved(items, at: 0, direction: .up) == items)
        #expect(MeetingTemplatesPageLogic.moved(items, at: 2, direction: .down) == items)
    }
}
