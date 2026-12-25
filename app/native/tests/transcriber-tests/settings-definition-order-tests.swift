// ───────────────────────────────────────────────────────────────
// MODULE: Settings Definition Order Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberApp

@Suite("Settings definition order")
@MainActor
struct SettingsDefinitionOrderTests {
    private func makeController() throws -> (TranscriberController, URL) {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let store = DictationStore(databaseURL: directory.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        let configStore = makeTestConfigStore(supportDirectory: directory)
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: configStore)
        return (controller, directory)
    }

    // Fails when a dimmed menu row with no step to take stops saying why.
    @Test("A choice that cannot run and offers no step says why under its name")
    func blockedChoiceSubtitle() {
        let role = TranscriberSetting.ChoiceHint(detail: "Live and final transcript")
        let step = TranscriberSetting.ChoiceHint(detail: "Not downloaded", fixTitle: "Download", fix: {})
        let why = "Not available on this Mac"
        #expect(TranscriberSettingControl.choiceSubtitle(maker: "Apple", hint: role, blockedReason: why)
                == "Apple · Not available on this Mac")
        #expect(TranscriberSettingControl.choiceSubtitle(maker: nil, hint: nil, blockedReason: why) == why)
        #expect(TranscriberSettingControl.choiceSubtitle(maker: "Apple", hint: role, blockedReason: nil)
                == "Apple · Live and final transcript")
        // A row with a step keeps its own line beside the button.
        #expect(TranscriberSettingControl.choiceSubtitle(maker: "NVIDIA", hint: step, blockedReason: "Not downloaded")
                == "NVIDIA · Not downloaded")
    }

    @Test("Every choice list leads with Off, Automatic or All when it has one, and scales ascend")
    func choiceOrder() throws {
        let (controller, directory) = try makeController()
        defer { try? FileManager.default.removeItem(at: directory) }
        let definitions = controller.settingsDefinitions() + controller.cleanupModelDefinitions()
        let neutralStarts = ["off", "automatic", "all", "auto"]
        var failures: [String] = []

        func isNeutral(id: String, label: String) -> Bool {
            let lowerID = id.lowercased()
            let lowerLabel = label.lowercased()
            return neutralStarts.contains { token in
                lowerID == token || lowerID.hasPrefix(token + "_")
                    || lowerLabel == token || lowerLabel.hasPrefix(token + " ") || lowerLabel.hasPrefix(token + "-")
            }
        }

        for definition in definitions {
            let snapshot = definition.snapshot(config: controller.config, source: .manualUI)
            let choices = snapshot.choices
            guard choices.count > 1 else { continue }
            let ids = Set(choices.map(\.id))
            // An on/off pair draws as a switch and its state word is not a choice list.
            if ids == ["on", "off"] { continue }

            if choices.contains(where: { isNeutral(id: $0.id, label: $0.label) }),
               !isNeutral(id: choices[0].id, label: choices[0].label) {
                failures.append("\(definition.id): neutral choice does not lead: \(choices.map(\.label))")
            }

            let numeric = choices.map { Double($0.id) }
            let numericCount = numeric.prefix { $0 != nil }.count
            let isNumericScale = numericCount >= 2 && numericCount >= choices.count - 1
            if isNumericScale {
                var seenNonNumeric = false
                var previous = -Double.infinity
                for (index, value) in numeric.enumerated() {
                    guard let value else {
                        seenNonNumeric = true
                        if index != choices.count - 1 {
                            failures.append("\(definition.id): numeric scale has a gap at \(choices[index].id)")
                        }
                        continue
                    }
                    if seenNonNumeric { failures.append("\(definition.id): numeric choice after a trailing word") }
                    if value <= previous { failures.append("\(definition.id): scale does not ascend at \(choices[index].id)") }
                    previous = value
                }
            }
        }

        let expectedScales: [String: [String]] = [
            "cua_thinking": ["low", "medium", "high", "xhigh", "max"],
            "summary_thinking": ["low", "medium", "high", "xhigh", "max"],
            "cotypist_length": ["word", "phrase", "sentence"],
            "cotypist_word_pause": ["fast", "normal", "relaxed"],
            "meeting_reminder_time": ["at_start", "one_minute", "three_minutes", "five_minutes"],
            "meeting_now_lead_time": ["at_start", "one_minute", "three_minutes", "five_minutes"],
        ]
        for (id, expected) in expectedScales {
            guard let definition = definitions.first(where: { $0.id == id }) else {
                failures.append("\(id): scale definition missing")
                continue
            }
            let actual = definition.snapshot(config: controller.config, source: .manualUI).choices.map(\.id)
            if actual != expected {
                failures.append("\(id): expected scale \(expected), got \(actual)")
            }
        }
        for failure in failures { Issue.record(Comment(rawValue: failure)) }
        #expect(failures.isEmpty)
    }
}
