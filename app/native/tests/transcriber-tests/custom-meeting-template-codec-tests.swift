// ───────────────────────────────────────────────────────────────
// MODULE: Custom Meeting Template Codec Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import TranscriberCore

@Suite("Custom meeting template codec")
struct CustomMeetingTemplateCodecTests {

    private func makeTemplate(
        name: String,
        prompt: String,
        icon: String = "square.and.pencil",
        skeleton: String? = nil
    ) -> CustomMeetingTemplate {
        CustomMeetingTemplate(name: name, prompt: prompt, icon: icon, skeleton: skeleton)
    }

    @Test("encode writes the version 2 envelope without IDs")
    func encodeWritesVersion2EnvelopeWithoutIDs() throws {
        let templates = [
            makeTemplate(name: "Weekly", prompt: "Review the week", icon: "calendar"),
            makeTemplate(name: "Retro", prompt: "What went well", icon: "square.and.pencil"),
        ]

        let data = try CustomMeetingTemplateCodec.encode(templates)
        let json = String(decoding: data, as: UTF8.self)
        let root = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(root["format"] as? String == "transcriber-templates")
        #expect(root["version"] as? Int == 2)
        let objects = try #require(root["templates"] as? [[String: Any]])
        #expect(objects.count == 2)
        for object in objects {
            #expect(Set(object.keys) == ["name", "prompt", "icon"])
        }
        #expect(data.last == 0x0A)
        #expect(json.contains("\n"))
        let lines = json.split(separator: "\n", omittingEmptySubsequences: false)
        #expect(lines.contains { $0.first == " " || $0.first == "\t" })

        let empty = try CustomMeetingTemplateCodec.encode([])
        #expect(empty.last == 0x0A)
        let emptyRoot = try #require(JSONSerialization.jsonObject(with: empty) as? [String: Any])
        #expect(emptyRoot["format"] as? String == "transcriber-templates")
        #expect(emptyRoot["version"] as? Int == 2)
        let emptyObjects = try #require(emptyRoot["templates"] as? [Any])
        #expect(emptyObjects.isEmpty)
        let decodedEmpty = try CustomMeetingTemplateCodec.decode(empty)
        #expect(decodedEmpty.isEmpty)
    }

    @Test("v2 round trip keeps name, prompt and icon and omits a nil skeleton")
    func roundTripKeepsNamePromptIcon() throws {
        let templates = [
            makeTemplate(name: "Weekly", prompt: "Summarize the week", icon: "calendar"),
            makeTemplate(name: "Retro", prompt: "What went well", icon: "square.and.pencil"),
        ]

        let data = try CustomMeetingTemplateCodec.encode(templates)
        let decoded = try CustomMeetingTemplateCodec.decode(data)

        #expect(decoded.count == templates.count)
        #expect(decoded.map(\.name) == templates.map(\.name))
        #expect(decoded.map(\.prompt) == templates.map(\.prompt))
        #expect(decoded.map(\.icon) == templates.map(\.icon))
        #expect(decoded.allSatisfy { $0.skeleton == nil })
        for (decodedTemplate, original) in zip(decoded, templates) {
            #expect(decodedTemplate.id != original.id)
        }
    }

    @Test("v2 round trip keeps a structured skeleton")
    func v2RoundTripKeepsSkeleton() throws {
        let skeleton = "# {{title}}\n\nDate: {{date}}\nAttendees: {{attendees}}\n\n## Summary\n{{summary}}\n"
        let original = makeTemplate(name: "Structured", prompt: "Keep it short.", skeleton: skeleton)
        let data = try CustomMeetingTemplateCodec.encode([original])
        let root = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let objects = try #require(root["templates"] as? [[String: Any]])
        #expect(objects.first?["skeleton"] as? String == skeleton)

        let decoded = try CustomMeetingTemplateCodec.decode(data)
        #expect(decoded.count == 1)
        #expect(decoded[0].skeleton == skeleton)

        let promptOnly = makeTemplate(name: "Prompt Only", prompt: "Just a prompt.")
        let promptOnlyData = try CustomMeetingTemplateCodec.encode([promptOnly])
        let promptOnlyRoot = try #require(JSONSerialization.jsonObject(with: promptOnlyData) as? [String: Any])
        let promptOnlyObjects = try #require(promptOnlyRoot["templates"] as? [[String: Any]])
        #expect(promptOnlyObjects.first?["skeleton"] == nil)
    }

    // Guards a description that got lost on the way to another library, and a chosen icon that a file
    // without icons replaced with the fallback.
    @Test("a file carries the description, and an entry without an icon keeps the chosen one")
    func descriptionTravelsAndIconStays() throws {
        let own = CustomMeetingTemplate(name: "Weekly", prompt: "Review", icon: "calendar", summary: "For the Friday review")
        let moved = CustomMeetingTemplateCodec.merge(try CustomMeetingTemplateCodec.decode(CustomMeetingTemplateCodec.encode([own])), into: [])
        #expect(moved.templates.first?.summary == "For the Friday review")
        #expect(moved.templates.first?.icon == "calendar")

        let file = try CustomMeetingTemplateCodec.decodeFile(Data(#"[{"name":" weekly ","prompt":"Review","description":7}]"#.utf8))
        let same = CustomMeetingTemplateCodec.merge(file.templates, into: [own], namesWithoutIcon: file.namesWithoutIcon)
        #expect(same.templates == [own])
        #expect(same.updatedCount == 0)

        let changed = try CustomMeetingTemplateCodec.decodeFile(Data(#"[{"name":"Weekly","prompt":"New"},{"name":"Other","prompt":"P"}]"#.utf8))
        let merged = CustomMeetingTemplateCodec.merge(changed.templates, into: [own], namesWithoutIcon: changed.namesWithoutIcon)
        #expect(merged.templates.map(\.icon) == ["calendar", MeetingTemplates.customIconFallback])
        #expect(merged.templates.map(\.prompt) == ["New", "P"])
        #expect(merged.templates.first?.summary == "For the Friday review")
    }

    @Test("decode accepts a legacy v1 bare array")
    func decodeAcceptsLegacyV1Array() throws {
        let legacy = Data(
            #"[{"name":"Weekly","prompt":"Review the week","icon":"calendar"},{"name":"Plain","prompt":"Keep it brief."}]"#.utf8
        )
        let templates = try CustomMeetingTemplateCodec.decode(legacy)
        #expect(templates.count == 2)
        #expect(templates[0].name == "Weekly")
        #expect(templates[0].prompt == "Review the week")
        #expect(templates[0].icon == "calendar")
        #expect(templates[0].skeleton == nil)
        #expect(templates[1].icon == MeetingTemplates.customIconFallback)
        #expect(templates.allSatisfy { $0.skeleton == nil })
    }

    @Test("decode accepts the app config shape with an optional skeleton")
    func decodeAcceptsConfigShape() throws {
        let config = Data(
            ##"{"custom_meeting_templates":[{"id":"abc","name":"A","prompt":"P","icon":"square.and.pencil","skeleton":"# {{title}}\n{{summary}}"},{"id":"def","name":"B","prompt":"Q"}],"other":1}"##.utf8
        )

        let templates = try CustomMeetingTemplateCodec.decode(config)

        #expect(templates.count == 2)
        #expect(templates[0].name == "A")
        #expect(templates[0].prompt == "P")
        #expect(templates[0].id != "abc")
        #expect(templates[0].skeleton == "# {{title}}\n{{summary}}")
        #expect(templates[1].skeleton == nil)
        #expect(templates[1].icon == MeetingTemplates.customIconFallback)

        let withoutIcon = Data(#"[{"name":"C","prompt":"R"}]"#.utf8)
        let fallbackTemplates = try CustomMeetingTemplateCodec.decode(withoutIcon)
        #expect(fallbackTemplates.count == 1)
        #expect(fallbackTemplates[0].icon == MeetingTemplates.customIconFallback)

        let empty = Data(#"{"custom_meeting_templates":[]}"#.utf8)
        let emptyTemplates = try CustomMeetingTemplateCodec.decode(empty)
        #expect(emptyTemplates.isEmpty)
    }

    @Test("decode refuses a newer version with a newer-version message")
    func decodeRefusesNewerVersion() {
        let future = Data(#"{"format":"transcriber-templates","version":3,"templates":[{"name":"A","prompt":"P"}]}"#.utf8)
        do {
            _ = try CustomMeetingTemplateCodec.decode(future)
            Issue.record("Expected a newer version refusal")
        } catch let error as CustomMeetingTemplateCodec.Error {
            #expect(error == .unsupportedVersion(3))
            let message = error.errorDescription ?? ""
            #expect(message.contains("newer version of Skilled Transcriber"))
            #expect(message.contains("3"))
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test("v2 decode accepts a skeleton-only entry without a prompt")
    func decodeAcceptsSkeletonOnlyEntry() throws {
        let data = Data(
            ##"{"format":"transcriber-templates","version":2,"templates":[{"name":"Skeleton Only","skeleton":"# {{title}}\n{{summary}}"}]}"##.utf8
        )
        let templates = try CustomMeetingTemplateCodec.decode(data)
        #expect(templates.count == 1)
        #expect(templates[0].name == "Skeleton Only")
        #expect(templates[0].prompt.isEmpty)
        #expect(templates[0].skeleton == "# {{title}}\n{{summary}}")
    }

    @Test("merge adds, updates and skips entries")
    func mergeAddsUpdatesAndSkips() {
        let existingID = UUID().uuidString
        let existing = CustomMeetingTemplate(
            id: existingID,
            name: "Weekly",
            prompt: "old",
            icon: "square.and.pencil"
        )
        let imported = [
            makeTemplate(name: "weekly ", prompt: "new"),
            makeTemplate(name: "Retro", prompt: "r"),
            makeTemplate(name: "   ", prompt: "x"),
            makeTemplate(name: "Empty", prompt: "  "),
        ]

        let result = CustomMeetingTemplateCodec.merge(imported, into: [existing])

        #expect(result.addedCount == 1)
        #expect(result.updatedCount == 1)
        #expect(result.skippedCount == 2)
        #expect(result.templates.count == 2)
        #expect(result.templates[0].id == existingID)
        #expect(result.templates[0].name == "Weekly")
        #expect(result.templates[0].prompt == "new")
        #expect(result.templates[1].name == "Retro")
        #expect(result.templates[1].id != result.templates[0].id)

        let repeated = CustomMeetingTemplateCodec.merge(imported, into: result.templates)

        #expect(repeated.addedCount == 0)
        #expect(repeated.updatedCount == 0)
        #expect(repeated.skippedCount == imported.count)
        #expect(repeated.templates.map(\.id) == result.templates.map(\.id))

        let identical = makeTemplate(name: "Retro", prompt: "r")
        let unchanged = CustomMeetingTemplateCodec.merge([identical], into: result.templates)

        #expect(unchanged.addedCount == 0)
        #expect(unchanged.updatedCount == 0)
        #expect(unchanged.skippedCount == 1)
    }

    @Test("decode rejects a file that is not a template list")
    func decodeRejectsWrongShape() {
        let invalidFiles = [
            Data(#"{"foo":1}"#.utf8),
            Data("not json".utf8),
            Data("[1,2]".utf8),
            Data(#"[{"name":"only name"}]"#.utf8),
        ]

        for data in invalidFiles {
            #expect(throws: CustomMeetingTemplateCodec.Error.invalidFormat) {
                try CustomMeetingTemplateCodec.decode(data)
            }
        }

        #expect(
            CustomMeetingTemplateCodec.Error.invalidFormat.errorDescription
                == "The file is not a valid Skilled Transcriber template list."
        )
    }

    @Test("merge keeps the first of repeated names")
    func mergeKeepsFirstOfRepeatedNames() {
        let imported = [
            makeTemplate(name: "Weekly", prompt: "p1"),
            makeTemplate(name: "weekly", prompt: "p2"),
        ]

        let first = CustomMeetingTemplateCodec.merge(imported, into: [])

        #expect(first.addedCount == 1)
        #expect(first.updatedCount == 0)
        #expect(first.skippedCount == 1)
        #expect(first.templates.count == 1)
        #expect(first.templates[0].name == "Weekly")
        #expect(first.templates[0].prompt == "p1")

        let existing = [
            CustomMeetingTemplate(id: "id-1", name: "N", prompt: "p1", icon: "square.and.pencil"),
            CustomMeetingTemplate(id: "id-2", name: "N", prompt: "p2", icon: "square.and.pencil"),
        ]
        let reimported = [
            makeTemplate(name: "N", prompt: "p1"),
            makeTemplate(name: "N", prompt: "p2"),
        ]

        let second = CustomMeetingTemplateCodec.merge(reimported, into: existing)

        #expect(second.addedCount == 0)
        #expect(second.updatedCount == 0)
        #expect(second.skippedCount == 2)
        #expect(second.templates == existing)
    }

    @Test("merge reports the names of the templates it replaced")
    func mergeReportsTheNamesItReplaced() {
        let existing = [
            CustomMeetingTemplate(id: "id-1", name: "Weekly", prompt: "old", icon: "square.and.pencil"),
            CustomMeetingTemplate(id: "id-2", name: "Retro", prompt: "keep", icon: "square.and.pencil"),
            CustomMeetingTemplate(id: "id-3", name: "Focus", prompt: "old", icon: "square.and.pencil"),
            CustomMeetingTemplate(id: "id-4", name: "Standup", prompt: "old", icon: "square.and.pencil"),
        ]
        let imported = [
            makeTemplate(name: "Standup", prompt: "new"),
            makeTemplate(name: "Weekly", prompt: "new"),
            makeTemplate(name: "Focus", prompt: "old", icon: "calendar"),
            makeTemplate(name: "Retro", prompt: "keep", icon: "square.and.pencil"),
        ]

        let result = CustomMeetingTemplateCodec.merge(imported, into: existing)

        #expect(result.addedCount == 0)
        #expect(result.updatedCount == 3)
        #expect(result.skippedCount == 1)
        // The replaced names follow the imported file and not the stored list.
        #expect(result.updatedNames == ["Standup", "Weekly", "Focus"])
        #expect(result.templates.map(\.name) == ["Weekly", "Retro", "Focus", "Standup"])

        // An entry whose prompt and icon already match changes nothing, so it names nothing.
        let repeated = CustomMeetingTemplateCodec.merge(imported, into: result.templates)
        #expect(repeated.updatedCount == 0)
        #expect(repeated.updatedNames.isEmpty)
    }

    @Test("merge compares skeleton, updates a changed skeleton and keeps id and name")
    func mergeComparesSkeleton() {
        let skeletonA = "# {{title}}\n{{summary}}"
        let skeletonB = "# {{title}}\n{{summary}}\n{{decisions}}"
        let existing = [
            CustomMeetingTemplate(id: "keep", name: "Structured", prompt: "Use it", icon: "calendar", skeleton: skeletonA),
        ]
        let same = CustomMeetingTemplateCodec.merge(
            [makeTemplate(name: "structured", prompt: "Use it", icon: "calendar", skeleton: skeletonA)],
            into: existing
        )
        #expect(same.updatedCount == 0)
        #expect(same.skippedCount == 1)
        #expect(same.templates == existing)

        let changed = CustomMeetingTemplateCodec.merge(
            [makeTemplate(name: "Structured", prompt: "Use it", icon: "calendar", skeleton: skeletonB)],
            into: existing
        )
        #expect(changed.updatedCount == 1)
        #expect(changed.skippedCount == 0)
        #expect(changed.updatedNames == ["Structured"])
        #expect(changed.templates[0].id == "keep")
        #expect(changed.templates[0].name == "Structured")
        #expect(changed.templates[0].skeleton == skeletonB)

        let added = CustomMeetingTemplateCodec.merge(
            [makeTemplate(name: "New One", prompt: "", icon: "calendar", skeleton: skeletonB)],
            into: []
        )
        #expect(added.addedCount == 1)
        #expect(added.templates[0].skeleton == skeletonB)
        #expect(added.templates[0].prompt.isEmpty)
    }

    @Test("merge skips an invalid skeleton entry and counts it with its placeholder error")
    func mergeSkipsInvalidSkeleton() {
        let imported = [
            makeTemplate(name: "Good", prompt: "Prompt", skeleton: "# {{title}}\n{{summary}}"),
            makeTemplate(name: "Bad", prompt: "Prompt", skeleton: "# {{owner}}"),
            makeTemplate(name: "Malformed", prompt: "Prompt", skeleton: "{{ title }}"),
        ]
        let result = CustomMeetingTemplateCodec.merge(imported, into: [])
        #expect(result.addedCount == 1)
        #expect(result.skippedCount == 2)
        #expect(result.templates.map(\.name) == ["Good"])
        let reason = result.firstInvalidSkeletonReason ?? ""
        #expect(reason.contains("owner"))
        #expect(reason.lowercased().contains("unknown"))
    }

    @Test("re-importing an own v2 export changes nothing")
    func reimportOwnExportChangesNothing() throws {
        let templates = [
            makeTemplate(name: "Weekly", prompt: "Review the week", icon: "calendar"),
            makeTemplate(name: "Structured", prompt: "Be brief", icon: "sparkles", skeleton: "# {{title}}\n{{summary}}"),
        ]
        let data = try CustomMeetingTemplateCodec.encode(templates)
        let decoded = try CustomMeetingTemplateCodec.decode(data)
        let first = CustomMeetingTemplateCodec.merge(decoded, into: [])
        #expect(first.addedCount == 2)
        let second = CustomMeetingTemplateCodec.merge(decoded, into: first.templates)
        #expect(second.addedCount == 0)
        #expect(second.updatedCount == 0)
        #expect(second.skippedCount == 2)
        #expect(second.templates == first.templates)
    }
}
