// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Chat Scope Picker
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import TranscriberCore

struct MeetingChatScopePicker: View {
    /// The sheet and the height of its meeting list.
    private static let sheetWidth: CGFloat = 580
    private static let meetingListHeight: CGFloat = 240

    let scope: MeetingChatScope
    let folders: [MeetingFolder]
    let meetings: [MeetingChatSourceChoice]
    let onChange: (MeetingChatScope) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var mode = 2
    @State private var folderID: Int64?
    @State private var selected = Set<Int64>()
    @State private var query = ""
    @FocusState private var queryFocused: Bool
    @State private var datesEnabled = false
    @State private var start = Date()
    @State private var end = Date()
    @State private var typedStart: TranscriberTypedDate?
    @State private var typedEnd: TranscriberTypedDate?
    @State private var refusedTyping = false
    private var dateBounds: ClosedRange<Date> { MeetingChatScopePolicy.dateBounds(meetings: meetings) }
    /// The range as leaving the field would commit it: the day still being typed wins and moves the
    /// other one when they cross. Nil when the typed text cannot be read.
    static func range(start: Date, end: Date, typedStart: TranscriberTypedDate?, typedEnd: TranscriberTypedDate?) -> (from: Date, through: Date)? {
        guard let from = TranscriberTypedDate.resolved(typedStart, committed: start),
              let through = TranscriberTypedDate.resolved(typedEnd, committed: end) else { return nil }
        return typedEnd == nil ? (from, max(from, through)) : (min(from, through), through)
    }
    private func bounded(_ date: Date) -> Date { min(max(Calendar.current.startOfDay(for: date), dateBounds.lowerBound), dateBounds.upperBound) }
    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            Label { Text("Meeting context") } icon: { TranscriberIcon(.archive, size: TranscriberTheme.glyphLarge) }.font(TranscriberTheme.title2())
            Text("Choose the meetings this conversation can search. Earlier answers keep their original sources.")
                .font(TranscriberTheme.font(.callout)).foregroundStyle(TranscriberTheme.textSecondary)
            // Tinted and compact: a scope filter in a sheet whose Apply button is the primary action.
            HStack(spacing: TranscriberTheme.spacing8) {
                Text("Search").accessibilityHidden(true)
                TranscriberSegmentedControl(
                    options: [0, 1, 2],
                    selection: $mode,
                    accessibilityLabel: "Search",
                    selectedKind: .tinted,
                    size: .compact,
                    title: { ["All saved meetings", "Folder", "Specific meetings"][$0] }
                )
            }
            if mode == 1 {
                let folderChoices = [TranscriberAction(id: "folder-choose", title: "Choose a folder", symbol: "folder")]
                    + folders.map { TranscriberAction(id: "folder-\($0.id)", title: $0.name, symbol: "folder") }
                let folderIndex = folderID.flatMap { id in folders.firstIndex(where: { $0.id == id }).map { $0 + 1 } } ?? 0
                TranscriberPopUpButton(itemID: "chat.scope.folder", label: "Folder", choices: folderChoices,
                                  selectedIndex: folderIndex, width: 220) { index in
                    folderID = index == 0 ? nil : folders[index - 1].id
                }
                Text("This folder only. Folders inside it are left out.").font(TranscriberTheme.font(.caption)).foregroundStyle(TranscriberTheme.textSecondary)
            }
            if mode == 2 {
                TranscriberSearchField("Find meetings by title", text: $query, isFocused: $queryFocused,
                                  accessibilityIdentifier: "chatScope.search")
                    .padding(TranscriberTheme.spacing8).background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
                HStack {
                    Text(selected.isEmpty ? "No meetings selected" : "\(selected.count) selected")
                        .font(TranscriberTheme.caption()).foregroundStyle(TranscriberTheme.textSecondary)
                    Spacer()
                    if !selected.isEmpty {
                        Button { selected.removeAll(); datesEnabled = false } label: { TranscriberButtonLabel("Clear selection") }
                            .buttonStyle(.transcriber(.quiet, size: .compact))
                    }
                }
                List(meetings.filter { query.isEmpty || $0.title.localizedCaseInsensitiveContains(query) }) { meeting in
                    Toggle(isOn: Binding(get: { selected.contains(meeting.id) }, set: { if $0 { selected.insert(meeting.id) } else { selected.remove(meeting.id) } })) {
                        VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) { Text(meeting.title).font(TranscriberTheme.calloutMedium()).foregroundStyle(TranscriberTheme.textPrimary).lineLimit(1); Text(meeting.startDate.formatted(date: .abbreviated, time: .shortened)).font(TranscriberTheme.font(.caption)).foregroundStyle(TranscriberTheme.textSecondary) }
                    }.toggleStyle(ZoomedCheckboxStyle(showsLabel: true))
                }.frame(height: rem(Self.meetingListHeight))
            }
            Toggle("Date range", isOn: $datesEnabled).toggleStyle(ZoomedCheckboxStyle(showsLabel: true)).disabled(meetings.isEmpty)
            if datesEnabled {
                HStack {
                    TranscriberDateField(itemID: "chat.scope.from", label: "From",
                                    selection: Binding(get: { start }, set: { start = bounded($0) }),
                                    range: dateBounds, width: 170, onTyping: { typedStart = $0; refusedTyping = false })
                    TranscriberDateField(itemID: "chat.scope.through", label: "Through",
                                    selection: Binding(get: { end }, set: { end = bounded($0) }),
                                    range: dateBounds, width: 170, onTyping: { typedEnd = $0; refusedTyping = false })
                }
                .onChange(of: start) { _, value in if end < value { end = value } }
                .onChange(of: end) { _, value in if start > value { start = value } }
                if refusedTyping {
                    Text("Enter a date like 2026-12-18.")
                        .font(TranscriberTheme.metadata()).foregroundStyle(TranscriberTheme.destructiveText)
                }
            }
            HStack {
                Spacer()
                Button { dismiss() } label: { TranscriberButtonLabel("Cancel") }
                    .buttonStyle(.transcriber(.secondary, size: .regular)).keyboardShortcut(.cancelAction)
                Button {
                    let selection: MeetingChatSelection
                    if mode == 1 { guard let folderID else { return }; selection = .folder(folderID) }
                    else { selection = mode == 2 ? .meetings(selected.sorted()) : .all }
                    let filtersEnabled = datesEnabled && !(mode == 2 && selected.isEmpty)
                    // Apply is clicked with the caret still in a date field, so what is typed there counts.
                    guard let (from, through) = Self.range(start: start, end: end, typedStart: typedStart, typedEnd: typedEnd) else {
                        refusedTyping = true
                        return
                    }
                    let candidate = MeetingChatScope(selection: selection, startDate: filtersEnabled ? Calendar.current.startOfDay(for: from) : nil,
                        endDateExclusive: filtersEnabled ? Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: through)) : nil)
                    guard MeetingChatScopePolicy.validDates(candidate) else { return }
                    onChange(candidate)
                    dismiss()
                } label: {
                    TranscriberButtonLabel("Apply")
                }.buttonStyle(.transcriber(.primary, size: .regular)).keyboardShortcut(.defaultAction).disabled(mode == 1 && folderID == nil)
            }
        }
        .font(TranscriberTheme.callout())
        .padding(TranscriberTheme.spacing24).frame(width: rem(Self.sheetWidth))
        .background(TranscriberTheme.backgroundBase)
        .onAppear {
            switch scope.selection { case .all: mode = 0; case .folder(let id): mode = 1; folderID = id; case .meetings(let ids): mode = 2; selected = Set(ids) }
            datesEnabled = !meetings.isEmpty && (scope.startDate != nil || scope.endDateExclusive != nil)
            start = bounded(scope.startDate ?? Calendar.current.date(byAdding: .day, value: -6, to: Calendar.current.startOfDay(for: Date()))!)
            end = bounded(scope.endDateExclusive.map { $0.addingTimeInterval(-1) } ?? Date())
            if start > end { start = end }
        }
    }
}
