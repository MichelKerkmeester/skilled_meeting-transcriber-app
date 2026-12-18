// ───────────────────────────────────────────────────────────────
// MODULE: Time Turner Recap View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI
import AIElementsSwift
import AppKit
import MuesliCore

// MARK: - 2. TIME TURNER RECAP VIEW
struct TimeTurnerRecapView: View {
    let day: Date
    var template: MuesliHistoryTask = .dailyRecap
    var query: String = ""
    var invocation: MuesliSkillInvocation?
    var meetingScope: MeetingChatScope?
    var selection: TimeTurnerRecapSelection? = nil
    let controller: MuesliController
    var onMeeting: ((MeetingChatCitation) -> Void)? = nil
    let onCapture: (VisualMemoryItem) -> Void
    @State private var model = TimeTurnerRecapModel()
    @State private var expanded = true
    @State private var copied = false
    @State private var schedulePresented = false
    @State private var sourcesPresented = false
    @State private var confirmRerun = false
    @State private var availabilityMessage: String? = "Checking history…"
    private var gatedRecap: Bool { template == .dailyRecap && invocation == nil }
    private var generationUnavailable: Bool { gatedRecap && availabilityMessage != nil }
    @State private var selectedSource: TimeTurnerRecapSource?
    private var memory: VisualMemoryController { controller.visualMemory }
    private var provider: MeetingSummaryBackendOption { .resolved(controller.config.timeTurnerGenerationConfig.meetingSummaryBackend) }
    private var selectedModel: String { MeetingTextGenerationClient.model(controller.config.timeTurnerGenerationConfig) }
    private var selectionID: String {
        template.id + "|" + query + "|" + (selection?.key ?? SavedTimeTurnerRecap.key(dayStart: Calendar.current.startOfDay(for: day), timeZone: Calendar.current.timeZone.identifier))
    }
    var body: some View {
        VStack(alignment: .leading, spacing: rem(14)) {
            ViewThatFits(in: .horizontal) {
                HStack { heading; Spacer(); actions }
                VStack(alignment: .leading, spacing: rem(10)) { heading; actions }
            }
            if model.hasGenerated, Set(model.includedInputs) != Set(TimeTurnerRecapInput.selected(controller.config)) {
                SettingsNote("Sources changed. Update when ready.")
            }
            if model.reused { SettingsNote("Up to date") }
            if model.hasGenerated, generationUnavailable, let availabilityMessage { SettingsNote(availabilityMessage) }
            if model.isLoading { ProgressView("Loading recap…").font(MuesliTheme.body()) }
            if !model.hasGenerated && !model.isGenerating && !model.isLoading {
                Text(gatedRecap ? (availabilityMessage ?? "Generate from this day’s selected sources using \(provider.label).") : "Uses the sources needed for your request.")
                    .font(MuesliTheme.caption()).foregroundStyle(.secondary)
            }
            if model.isGenerating {
                HStack(spacing: rem(8)) {
                    ProgressView().controlSize(MuesliTheme.controlSize(.small))
                    Text("Reading selected sources…").font(MuesliTheme.caption())
                }.accessibilityElement(children: .combine)
            }
            if let error = model.error { Text(error).font(MuesliTheme.caption()).foregroundStyle(MuesliTheme.warningText) }
            if model.hasGenerated, expanded {
                if model.insights.isEmpty {
                    Text("No supported takeaways in the sampled history.").font(MuesliTheme.body()).foregroundStyle(.secondary)
                }
                ForEach(TimeTurnerRecapInsight.Section.allCases, id: \.self) { section in
                    let insights = model.insights.filter { $0.section == section }
                    if !insights.isEmpty {
                        VStack(alignment: .leading, spacing: rem(10)) {
                            if template.templatePrompt == nil {
                                HStack {
                                    Text(section.title).font(MuesliTheme.headline())
                                    if section == .followUps, model.savedKey != nil {
                                        Spacer()
                                        Button {
                                            controller.appState.timeTurnerFocusedTodo = nil
                                            controller.appState.timeTurnerSection = .todos
                                        } label: { MuesliIcon(.listChecks, size: MuesliTheme.glyphSmall) }
                                        .controlSize(MuesliTheme.controlSize(.small)).help("View to-dos").accessibilityLabel("View to-dos")
                                    }
                                }
                            }
                            ForEach(insights) { insight in
                                VStack(alignment: .leading, spacing: rem(7)) {
                                    if template.templatePrompt != nil {
                                        AIResponse(insight.text)
                                    } else {
                                        Text(insight.text).font(MuesliTheme.body()).textSelection(.enabled)
                                    }
                                    ViewThatFits(in: .horizontal) {
                                        HStack(spacing: rem(8)) { sourceButtons(insight) }
                                        VStack(alignment: .leading, spacing: rem(6)) { sourceButtons(insight) }
                                    }
                                }
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                Text(model.savedKey == nil ? "Based on sampled excerpts · Temporary recap" : "Based on sampled excerpts · Saved on this Mac")
                    .font(MuesliTheme.caption()).foregroundStyle(.secondary)
            }
        }
        .padding(rem(18))
        .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: rem(16)))
        .overlay(RoundedRectangle(cornerRadius: rem(16)).stroke(MuesliTheme.surfaceBorder).allowsHitTesting(false))
        .task(id: selectionID) {
            if invocation != nil { generate() }
            else if template == .dailyRecap {
                await model.load(day: day, selection: selection, root: memory.store?.root, databaseURL: controller.timeTurnerRecapDatabaseURL)
            } else { model.cancel(clear: true) }
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(5)) } catch { return }
                await model.revalidate(root: memory.store?.root, databaseURL: controller.timeTurnerRecapDatabaseURL)
            }
        }
        .task(id: selectionID + "|\(memory.catalogRevision)|\(String(describing: memory.captureReadyAt))") {
            guard gatedRecap else { availabilityMessage = nil; return }
            availabilityMessage = "Checking history…"
            guard let interval = selection?.interval ?? Calendar.current.dateInterval(of: .day, for: day) else { return }
            let root = memory.store?.root
            while !Task.isCancelled {
                do {
                    let availability = try await Task.detached(priority: .utility) {
                        try TimeTurnerRecapAvailability.read(root: root, interval: interval)
                    }.value
                    guard !Task.isCancelled else { return }
                    availabilityMessage = availability.message
                    // Catalog changes restart this task. Only warmup needs a timer.
                    guard case .waiting(let deadline) = availability else { return }
                    try await Task.sleep(for: .seconds(max(0.1, deadline.timeIntervalSinceNow)))
                } catch {
                    guard !Task.isCancelled else { return }
                    availabilityMessage = "Screen history is temporarily unavailable."
                    do { try await Task.sleep(for: .seconds(5)) } catch { return }
                }
            }
        }
        .task(id: copied) {
            guard copied else { return }
            do { try await Task.sleep(for: .seconds(2)) } catch { return }
            copied = false
        }
        .sheet(item: $selectedSource) { source in
            if let history = source.history {
                RecapHistoryPreview(source: history, databaseURL: controller.timeTurnerRecapDatabaseURL)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .timeTurnerRecapSaved)) { event in
            guard template == .dailyRecap, invocation == nil else { return }
            let key = selection?.key ?? SavedTimeTurnerRecap.key(dayStart: Calendar.current.startOfDay(for: day), timeZone: Calendar.current.timeZone.identifier)
            guard event.object as? String == key else { return }
            let requested = selectionID
            Task {
                guard requested == selectionID, !model.isGenerating else { return }
                await model.load(day: day, selection: selection, root: memory.store?.root, databaseURL: controller.timeTurnerRecapDatabaseURL)
            }
        }
        .onChange(of: model.requestID) { _, _ in selectedSource = nil }
        .onChange(of: selectionID) { _, _ in copied = false }
        .onDisappear { model.cancel(clear: true) }
    }
    private var heading: some View {
        VStack(alignment: .leading, spacing: rem(4)) {
            HStack(spacing: rem(8)) {
                MuesliIcon(.fileText, size: MuesliTheme.glyphMedium).foregroundStyle(MuesliTheme.accent)
                Text(template.title).font(MuesliTheme.headline())
            }
            if let selection, selection.timeZone != Calendar.current.timeZone.identifier {
                Text("\(selection.dayLabel) · \(selection.timeZone)")
                    .font(MuesliTheme.caption()).foregroundStyle(.secondary)
            }
            if let date = model.generatedAt {
                Text("Generated \(date.formatted(date: .abbreviated, time: .shortened))").font(MuesliTheme.caption()).foregroundStyle(.secondary)
            }
            Text(model.hasGenerated ? "\(model.providerLabel) · \(model.modelLabel)" : "\(provider.label) · \(selectedModel)").font(MuesliTheme.caption()).foregroundStyle(.secondary)
                .help("Generation sends text from your selected sources to your selected Time Turner provider. Local endpoints process according to their configuration. Screenshots are not uploaded.")
        }
    }
    /// The recap sources pull-down: Time Turner always included, then the source kinds as a
    /// checkbox section that stays open while several are flipped in a run.
    private var recapSourceSections: [MuesliActionSection] {
        var sections: [MuesliActionSection] = [
            MuesliActionSection(id: "recap-source-always", actions: [
                MuesliAction(id: "recap-source-time-turner", title: "Time Turner", symbol: "checkCircle",
                             isEnabled: false, subtitle: "Always included"),
            ]),
        ]
        let sourceRows = TimeTurnerRecapInput.allCases.map { source in
            let isOn = controller.config[keyPath: source.configKey]
            return MuesliAction(id: "recap-source-\(source.rawValue)", title: source.label, symbol: "circle",
                                mark: isOn ? .on : .off) { [weak controller] in
                controller?.setSettingFromUI(source.settingID, value: isOn ? "off" : "on")
            }
        }
        sections.append(MuesliActionSection(id: "recap-sources", title: "Sources", actions: sourceRows,
                                            kind: .checkbox, staysOpen: true))
        return sections
    }

    /// The recap options pull-down: Check for updates, the Versions page when more than one
    /// version is saved, then Generate again… apart.
    private var recapOptionsSections: [MuesliActionSection] {
        var first: [MuesliAction] = [
            MuesliAction(id: "recap-check-updates", title: "Check for updates", symbol: "arrowClockwise",
                         isEnabled: !generationUnavailable) { generate() },
        ]
        if model.versions.count > 1 {
            let versionRows = model.versions.map { version in
                MuesliAction(id: "recap-version-\(version.key)",
                             title: version.model + " · " + version.generatedAt.formatted(date: .abbreviated, time: .shortened),
                             symbol: "clock", mark: model.savedKey == version.key ? .on : .off) {
                    Task {
                        await model.load(day: day, selection: TimeTurnerRecapSelection(version),
                                         root: memory.store?.root, databaseURL: controller.timeTurnerRecapDatabaseURL)
                    }
                }
            }
            first.append(MuesliAction(id: "recap-versions", title: "Versions", symbol: "clock.arrow.circlepath",
                                      children: [MuesliActionSection(id: "recap-versions-list", actions: versionRows, kind: .radio)]))
        }
        return [
            MuesliActionSection(id: "recap-options", actions: first),
            MuesliActionSection(id: "recap-regenerate", actions: [
                MuesliAction(id: "recap-generate-again", title: "Generate again…", symbol: "arrowClockwise",
                             isEnabled: !generationUnavailable) { confirmRerun = true },
            ]),
        ]
    }

    private var actions: some View {
        HStack(spacing: rem(10)) {
            if template == .dailyRecap && invocation == nil {
                Button { schedulePresented.toggle() } label: { MuesliIcon(.gearSix, size: MuesliTheme.glyphMedium) }
                    .accessibilityLabel("Daily recap settings").help("Model and automatic recap schedule")
                    .popover(isPresented: $schedulePresented) { RecapScheduleSettings(controller: controller) }
            }
            MuesliMenuTrigger(itemID: "recap.sources", title: "Recap sources",
                              sections: recapSourceSections, keepsSectionTitles: true,
                              help: "Choose sources", variant: .list) {
                MuesliIcon(.stack, size: MuesliTheme.glyphMedium)
            }
            .accessibilityLabel("Recap sources")
            .accessibilityIdentifier("recap.sources")
            .disabled(model.isGenerating)
            if model.hasGenerated {
                Button {
                    let requestID = model.requestID
                    let selectedDay = selectionID
                    Task {
                        await model.revalidate(root: memory.store?.root, databaseURL: controller.timeTurnerRecapDatabaseURL)
                        guard selectedDay == selectionID, requestID == model.requestID,
                              model.hasGenerated, !model.isGenerating else { return }
                        let text = template.templatePrompt == nil ? TimeTurnerRecap.plainText(model.insights) : model.insights.map(\.text).joined(separator: "\n\n")
                        guard !text.isEmpty else { return }
                        NSPasteboard.general.clearContents()
                        copied = NSPasteboard.general.setString(text, forType: .string)
                        if copied { ProductAnalytics.event(.recap, .result_action, fields: [.action: .copy]) }
                    }
                } label: {
                    MuesliIcon(copied ? .check : .copy, size: MuesliTheme.glyphMedium)
                }
                .accessibilityLabel(copied ? "Copied" : "Copy summary")
                .disabled(model.isGenerating || model.isLoading || model.insights.isEmpty)
                .help("Copy summary text without screenshot references or model details")
            }
            if model.isGenerating {
                Button { model.cancel() } label: { MuesliIcon(.stop, size: MuesliTheme.glyphMedium, weight: .state) }
                    .accessibilityLabel("Cancel generation").help("Cancel generation")
            } else if !model.hasGenerated || model.providerLabel != provider.label || model.modelLabel != selectedModel
                        || Set(model.includedInputs) != Set(TimeTurnerRecapInput.selected(controller.config)) {
                Button { expanded = true; generate() } label: {
                    Label { Text(model.hasGenerated ? "Update" : "Generate") } icon: { MuesliIcon(.sparkle, size: MuesliTheme.glyphMedium) }
                        .font(MuesliTheme.font(size: 12, weight: .semibold))
                        .padding(.horizontal, MuesliTheme.spacing12)
                        .frame(minHeight: rem(28))
                }
                .buttonStyle(.muesli(.primary)).disabled(model.isLoading || generationUnavailable)
                .help("Use \(selectedModel); keep previous versions")
            }
            if model.hasGenerated {
                MuesliMenuTrigger(itemID: "recap.options", title: "Recap options",
                                  sections: recapOptionsSections, keepsSectionTitles: true,
                                  help: "Updates and saved versions", variant: .list) {
                    MuesliIcon(.dotsThree, size: MuesliTheme.glyphMedium)
                }
                .fixedSize()
                .accessibilityLabel("Recap options")
                .disabled(model.isGenerating || model.isLoading)
                .confirmationDialog("Generate another version?", isPresented: $confirmRerun) {
                    Button("Generate") { generate(force: true) }.disabled(generationUnavailable)
                    Button("Cancel", role: .cancel) {}
                } message: { Text("This runs the model again and may use paid credits. Your saved versions and to-do state are preserved.") }
            }
            if model.hasGenerated {
                Button { expanded.toggle() } label: { MuesliIcon(expanded ? .caretUp : .caretDown, size: MuesliTheme.glyphMedium) }
                    .accessibilityLabel(expanded ? "Collapse recap" : "Expand recap")
            }
        }
    }
    private func generate(force: Bool = false) {
        model.generate(day: day, selection: selection, root: memory.store?.root,
            databaseURL: controller.timeTurnerRecapDatabaseURL, config: controller.config,
            template: template, query: query, skillPrompt: invocation?.prompt, meetingScope: meetingScope, force: force)
    }

    @ViewBuilder private func sourceButtons(_ insight: TimeTurnerRecapInsight) -> some View {
        ForEach(insight.sources, id: \.self) { id in
            if let source = model.sources.first(where: { $0.id == id }) {
                Button {
                    let requestID = model.requestID
                    Task {
                        await model.revalidate(root: memory.store?.root, databaseURL: controller.timeTurnerRecapDatabaseURL)
                        guard requestID == model.requestID, model.hasGenerated, model.sources.contains(where: { $0.id == source.id }) else { return }
                        if let capture = source.capture, let root = memory.store?.root {
                            // Archives may move a capture without changing its evidence identity.
                            let current = try? await Task.detached(priority: .utility) {
                                try VisualMemoryStore(root: root, readOnly: true).moment(id: capture.id)
                            }.value
                            guard requestID == model.requestID, let current else { return }
                            onCapture(current)
                        }
                        else if source.history != nil { selectedSource = source }
                        else if let meeting = source.meeting {
                            if let onMeeting { onMeeting(meeting) }
                            else { controller.showMeetingChatSource(.init(citation: meeting, sessionID: UUID()), fromTimeTurner: true) }
                        }
                    }
                } label: {
                    if let capture = source.capture {
                        RecapCaptureThumbnail(captureID: capture.id, date: source.date, memory: memory)
                    } else {
                        Label { Text(source.history.map { $0.kind.label + " · " + source.date.formatted(date: .omitted, time: .shortened) } ?? source.title) } icon: { MuesliIcon((source.history == nil) ? .chatCenteredText : .fileText, size: MuesliTheme.glyphMedium) }
                            .font(MuesliTheme.caption()).lineLimit(1).padding(rem(8))
                            .background(MuesliTheme.backgroundDeep, in: RoundedRectangle(cornerRadius: rem(8)))
                    }
                }.buttonStyle(.plain)
                    .accessibilityLabel(source.capture != nil ? "Open screenshot at \(source.date.formatted(date: .omitted, time: .shortened))" : source.title)
                    .help(source.excerpt)
            }
        }
    }
}


// MARK: - 3. RECAP CAPTURE THUMBNAIL
/// Resolve the current media location: saved recap snapshots can predate compaction.
private struct RecapCaptureThumbnail: View {
    let captureID: String
    let date: Date
    let memory: VisualMemoryController
    @State private var capture: VisualMemoryItem?
    @State private var loaded = false

    var body: some View {
        VStack(alignment: .leading, spacing: rem(6)) {
            Group {
                if let capture {
                    // A pixel budget at actual size, so the thumbnail stays sharp as the window grows.
                    MemoryImageView(item: capture, memory: memory, maximumSize: 320, compact: true)
                } else if loaded {
                    Label { Text("Preview unavailable") } icon: { MuesliIcon(.image, size: MuesliTheme.glyphMedium) }
                        .font(MuesliTheme.caption()).foregroundStyle(.secondary)
                } else {
                    ProgressView().controlSize(MuesliTheme.controlSize(.small))
                }
            }
            .frame(width: rem(144), height: rem(90))
            .background(MuesliTheme.backgroundDeep)
            .clipShape(RoundedRectangle(cornerRadius: rem(6)))
            Text(date.formatted(date: .omitted, time: .shortened))
                .font(MuesliTheme.caption()).foregroundStyle(MuesliTheme.textSecondary)
        }
        .padding(rem(6))
        .background(MuesliTheme.backgroundDeep, in: RoundedRectangle(cornerRadius: rem(10)))
        .overlay(RoundedRectangle(cornerRadius: rem(10)).stroke(MuesliTheme.surfaceBorder).allowsHitTesting(false))
        .contentShape(RoundedRectangle(cornerRadius: rem(10)))
        .task(id: "\(captureID)|\(memory.catalogRevision)") {
            guard let root = memory.store?.root else { loaded = true; return }
            let id = captureID
            let current = try? await Task.detached(priority: .utility) {
                try VisualMemoryStore(root: root, readOnly: true).moment(id: id)
            }.value
            guard !Task.isCancelled else { return }
            capture = current
            loaded = true
        }
    }
}


// MARK: - 4. RECAP SOURCE SETTINGS
private struct RecapSourceSettings: View {
    let controller: MuesliController
    @State private var presentationCatalog = SettingsPresentationCatalog()
    var body: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
            Text("Skill sources").font(MuesliTheme.font(size: 18, weight: .semibold))
            SettingsRow(label: "Time Turner", controlWidth: nil) {
                Label { Text("Always included") } icon: { MuesliIcon(.checkCircle, size: MuesliTheme.glyphMedium, weight: .state) }
                    .font(MuesliTheme.font(size: 12)).foregroundStyle(MuesliTheme.textSecondary)
            }
            Divider()
            ForEach(TimeTurnerRecapInput.allCases, id: \.self) { source in
                SettingsRow(label: source.label, controlWidth: nil) {
                    MuesliSettingControl(controller: controller, id: source.settingID)
                }
            }
            SettingsNote("Used by all skills. Saved recaps change only when updated.")
            SettingsNote("Saved chats use the conversation’s update date; messages may be older.")
        }
        .padding(rem(20)).frame(width: rem(360))
        .environment(\.muesliSettingDefinitions, presentationCatalog.definitions(for: controller))
    }
}

// MARK: - 5. RECAP HISTORY PREVIEW
private struct RecapHistoryPreview: View {
    let source: TimeTurnerRecapHistorySource
    let databaseURL: URL
    @Environment(\.dismiss) private var dismiss
    @State private var text: String?
    @State private var error: String?
    var body: some View {
        VStack(alignment: .leading, spacing: rem(12)) {
            HStack {
                Text(source.kind.label).font(MuesliTheme.headline())
                Spacer()
                Button("Done") { dismiss() }
            }
            Text(source.date.formatted(date: .abbreviated, time: .shortened))
                .font(MuesliTheme.caption()).foregroundStyle(MuesliTheme.textSecondary)
            if let text { ScrollView { Text(text).font(MuesliTheme.body()).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading) } }
            else if let error { Text(error).font(MuesliTheme.body()) }
            else { ProgressView() }
        }
        .padding(rem(20)).frame(minWidth: rem(380), idealWidth: rem(600), minHeight: rem(300), idealHeight: rem(480))
        .background(MuesliTheme.backgroundBase)
        .task {
            repeat {
                do {
                    let source = source, databaseURL = databaseURL
                    let current = try await Task.detached(priority: .utility) {
                        try TimeTurnerRecapHistory(databaseURL: databaseURL).read(kind: source.kind, id: source.id)
                    }.value
                    guard !Task.isCancelled else { return }
                    guard let current, current.revision == source.revision else {
                        text = nil; error = "This source changed or was removed."; return
                    }
                    text = current.text; error = nil
                } catch { text = nil; self.error = "This source is temporarily unavailable." }
                do { try await Task.sleep(for: .seconds(5)) } catch { return }
            } while !Task.isCancelled
        }
    }
}
