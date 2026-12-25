// ───────────────────────────────────────────────────────────────
// MODULE: Calendar Integration Views
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import EventKit
import Observation
import SwiftUI

/// Calendar accounts remain owned by macOS; Transcriber only selects which calendars to use.
@MainActor
enum CalendarIntegration {
    static let calendarIcon: NSImage = {
        let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.iCal")
        return NSWorkspace.shared.icon(forFile: url?.path ?? "/System/Applications/Calendar.app")
    }()

    static func openAccounts() {
        openSettings("com.apple.Internet-Accounts-Settings.extension")
    }

    static func openPrivacy() {
        openSettings("com.apple.preference.security?Privacy_Calendars")
    }

    private static func openSettings(_ pane: String) {
        guard let url = URL(string: "x-apple.systempreferences:\(pane)") else { return }
        if !NSWorkspace.shared.open(url),
           let fallback = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.systempreferences") {
            NSWorkspace.shared.open(fallback)
        }
    }

    static func openCalendar() {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.iCal") else { return }
        NSWorkspace.shared.open(url)
    }
}

/// Shared by onboarding, Meetings, and the General permissions row. Refresh only
/// at lifecycle boundaries or after a user request; reading status never prompts.
@MainActor
@Observable
final class CalendarPermissionState {
    private(set) var status: EKAuthorizationStatus
    private(set) var requesting = false
    private(set) var errorMessage: String?
    private let readStatus: () -> EKAuthorizationStatus
    private let requestFullAccess: () async throws -> Bool

    init(
        readStatus: @escaping () -> EKAuthorizationStatus = {
            EKEventStore.authorizationStatus(for: .event)
        },
        requestFullAccess: @escaping () async throws -> Bool = {
            try await EKEventStore().requestFullAccessToEvents()
        }
    ) {
        self.readStatus = readStatus
        self.requestFullAccess = requestFullAccess
        status = readStatus()
    }

    var granted: Bool { status == .fullAccess || status == .authorized }
    var canRequest: Bool { status == .notDetermined }

    func refresh() {
        status = readStatus()
        if granted { errorMessage = nil }
    }

    func requestAccess() async {
        refresh()
        guard canRequest, !requesting else { return }
        requesting = true
        errorMessage = nil
        defer {
            refresh()
            requesting = false
        }
        do {
            _ = try await requestFullAccess()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

/// Distinguishes an empty result from a read that has not completed yet.
/// Track overlapping Settings refreshes so one completion cannot hide another.
struct CalendarSourceRefreshState {
    private(set) var pendingCount = 0
    private(set) var hasLoaded = false

    var isLoading: Bool { !hasLoaded || pendingCount > 0 }
    var needsInitialRefresh: Bool { !hasLoaded && pendingCount == 0 }

    mutating func begin() { pendingCount += 1 }

    mutating func finish(completed: Bool) {
        precondition(pendingCount > 0)
        pendingCount -= 1
        if completed { hasLoaded = true }
    }
}

// MARK: - Calendar accounts and write consent

/// Per-account write-access consent. Every account starts read-only: an absent or false flag
/// means no write scope is requested and the editing UI stays hidden. The default store keeps
/// the flags in UserDefaults; previews and tests can use the in-memory form.
final class CalendarWriteConsentStore {
    static let shared = CalendarWriteConsentStore()
    static let keyPrefix = "calendarAccountWriteConsent."

    private let defaults: UserDefaults?
    private var memory: [String: Bool]

    init(defaults: UserDefaults? = .standard, initialConsent: [String: Bool] = [:]) {
        self.defaults = defaults
        self.memory = initialConsent.filter { $0.value }
    }

    func isConsented(_ accountID: String) -> Bool {
        if let defaults {
            return defaults.bool(forKey: Self.keyPrefix + accountID)
        }
        return memory[accountID] ?? false
    }

    func setConsent(_ granted: Bool, for accountID: String) {
        if let defaults {
            if granted {
                defaults.set(true, forKey: Self.keyPrefix + accountID)
            } else {
                defaults.removeObject(forKey: Self.keyPrefix + accountID)
            }
        } else if granted {
            memory[accountID] = true
        } else {
            memory.removeValue(forKey: accountID)
        }
    }
}

enum CalendarAccountsPresentation {
    static func microsoftStatus(configured: Bool) -> String {
        configured
            ? "Microsoft Graph is configured."
            : "Microsoft Graph is not configured. Add a Microsoft Graph client ID in Settings to connect Outlook calendars."
    }

    /// Beside Add event while no account may be written to: what to do and where.
    static let addEventNeedsEditing = "To add events, allow editing on an account below."

    /// Where Microsoft keeps the app registrations, and with them the ID the setup asks for.
    static let appRegistrationsURL = URL(string: "https://portal.azure.com/#view/Microsoft_AAD_RegisteredApps/ApplicationsListBlade")

    static func writeAccessLabel(consented: Bool) -> String {
        consented ? "Can edit events" : "View only"
    }

    /// Whether anything can supply meetings: macOS, or a connected account that is switched on.
    /// They are separate permissions, so macOS access being off says nothing about the accounts.
    static func suppliesMeetings(macAccess: Bool, accounts: [CalendarAccount]) -> Bool {
        macAccess || accounts.contains { $0.isEnabled && $0.provider != .apple }
    }

    static func consentButtonTitle(consented: Bool) -> String {
        consented ? "Turn off editing" : "Allow editing"
    }
}

/// Lists the Google and Microsoft calendar accounts with their include switch and per-account
/// write-access consent step, names the not-configured state when no Graph client id is set,
/// and connects accounts. The event forms take this card's place through `CalendarEventForms`.
struct CalendarAccountsControl: View {
    let accounts: [CalendarAccount]
    let consent: [String: Bool]
    let microsoftConfigured: Bool
    let microsoftClientID: String
    let onSetEnabled: (CalendarAccount, Bool) -> Void
    let onSetWriteConsent: (CalendarAccount, Bool) -> Void
    let onSetMicrosoftClientID: (String) -> Void
    let onConnectGoogle: () -> Void
    let onConnectMicrosoft: () -> Void
    var refreshing = false
    @State var setupExpanded = false
    @State var pendingConsent: CalendarAccount?
    @State private var typedClientID: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openURL) private var openURL

    var body: some View {
        CalendarCard(title: "Calendar accounts") {
            // A refresh of known accounts says so beside the title, so the rows never jump.
            if refreshing && !accounts.isEmpty {
                TranscriberShimmer("Checking…").font(TranscriberTheme.caption())
            }
            Button(action: onConnectGoogle) { TranscriberButtonLabel("Connect Google") }
                .buttonStyle(.transcriber(.secondary, size: .regular))
            Button {
                // Without a Graph client ID the setup row opens first, so the field is in reach.
                if microsoftConfigured { onConnectMicrosoft() } else { setupExpanded = true }
            } label: { TranscriberButtonLabel("Connect Microsoft") }
                .buttonStyle(.transcriber(.secondary, size: .regular))
        } content: {
            if accounts.isEmpty && refreshing {
                // Two rows as high as two accounts, so the setup row below stands still when they
                // arrive. The words take the first row's address line and so add no height.
                TranscriberSkeletonRows(count: 2, height: .double, label: "Checking calendar access…",
                                        controls: CalendarCardMetrics.loadingAccountRow(caption: "Checking calendar access…"))
            } else if accounts.isEmpty {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    Text("No accounts connected")
                        .font(TranscriberTheme.headline())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    Text("Connect Google or Microsoft and allow editing to add events.")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
                .padding(.vertical, CalendarCardMetrics.rowPadding)
            } else {
                ForEach(Array(accounts.enumerated()), id: \.element.id) { index, account in
                    if index > 0 { CalendarCardRule() }
                    CalendarAccountRowView(
                        account: account,
                        isConsented: consent[account.id] ?? false,
                        onSetEnabled: { onSetEnabled(account, $0) },
                        onSetWriteConsent: { granted in
                            if granted { pendingConsent = account } else { onSetWriteConsent(account, false) }
                        }
                    )
                    if pendingConsent?.id == account.id { consentCard(account) }
                }
            }
            CalendarCardRule()
            setupRow
        }
        .onChange(of: accounts.map(\.id)) { _, ids in
            if let pendingConsent, !ids.contains(pendingConsent.id) { self.pendingConsent = nil }
        }
    }

    /// The account and the scope are named before the provider's own consent opens, and Cancel
    /// leaves the account exactly as it was.
    private func consentCard(_ account: CalendarAccount) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            Text("Allow editing for \(account.email)?")
                .font(TranscriberTheme.headline())
                .foregroundStyle(TranscriberTheme.textPrimary)
            Text("\(account.provider.name) will ask for permission to create and change events on this account.")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: TranscriberTheme.spacing8) {
                Spacer(minLength: 0)
                Button { pendingConsent = nil } label: { TranscriberButtonLabel("Cancel") }
                    .buttonStyle(.transcriber(.secondary, size: .regular))
                    .keyboardShortcut(.cancelAction)
                Button {
                    pendingConsent = nil
                    onSetWriteConsent(account, true)
                } label: { TranscriberButtonLabel("Continue to \(account.provider.name)") }
                    .buttonStyle(.transcriber(.primary, size: .regular))
            }
        }
        .padding(CalendarCardMetrics.innerPadding)
        .background(TranscriberTheme.backgroundBase, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        .overlay(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
            .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline))
        .padding(.bottom, CalendarCardMetrics.rowPadding)
    }

    /// The Graph client ID is only needed for Microsoft, so it stays folded under one row that
    /// says whether it is configured. It folds like every other collapsed row.
    private var setupRow: some View {
        DisclosureGroup(isExpanded: Binding(get: { setupExpanded }, set: { expanded in
            withAnimation(TranscriberMotion.animation(TranscriberMotion.reveal, reduceMotion: reduceMotion)) {
                setupExpanded = expanded
            }
        })) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                CalendarFormRow(label: "Client ID", controlColumn: SettingsLayout.controlWidth) {
                    CalendarField(placeholder: "Application (client) ID", text: clientID,
                                  accessibilityLabel: "Application (client) ID", onSubmit: saveClientID)
                        .accessibilityHint(CalendarAccountsPresentation.microsoftStatus(configured: microsoftConfigured))
                    Button(action: saveClientID) { TranscriberButtonLabel("Save") }
                        .buttonStyle(.transcriber(.secondary, size: .regular))
                        .disabled(clientID.wrappedValue == microsoftClientID)
                }
                CalendarFittedLine(minimum: CalendarCardMetrics.setupHintWidth) {
                    Text("Copy the Application (client) ID of your Microsoft app registration.")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                } trailing: {
                    Button {
                        if let url = CalendarAccountsPresentation.appRegistrationsURL { openURL(url) }
                    } label: { TranscriberButtonLabel("Open app registrations") }
                        .buttonStyle(.transcriber(.secondary, size: .regular))
                        .fixedSize()
                }
            }
            .padding(.top, TranscriberTheme.spacing8)
            .padding(.bottom, CalendarCardMetrics.rowPadding)
        } label: {
            HStack(spacing: TranscriberTheme.spacing8) {
                // The disclosure inks this word, so it brightens under the pointer.
                Text("Microsoft Graph setup")
                    .font(TranscriberTheme.caption())
                Spacer(minLength: 0)
                Text(microsoftConfigured ? "Configured" : "Not configured")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(microsoftConfigured ? TranscriberTheme.textSecondary : TranscriberTheme.warningText)
            }
            .frame(height: CalendarCardMetrics.setupRowHeight)
        }
        .disclosureGroupStyle(TranscriberDisclosureStyle(
            metric: { rem($0) },
            labelInk: setupExpanded ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary))
    }

    private var clientID: Binding<String> {
        Binding(get: { typedClientID ?? microsoftClientID }, set: { typedClientID = $0 })
    }

    private func saveClientID() {
        guard let typed = typedClientID?.trimmingCharacters(in: .whitespacesAndNewlines) else { return }
        typedClientID = nil
        if typed != microsoftClientID { onSetMicrosoftClientID(typed) }
    }
}

/// The calendars macOS holds: the access state, then the sources once access is granted. While
/// access is off the card says so with its one way back and leaves the account card alone.
struct CalendarMacCard<Sources: View>: View {
    let granted: Bool
    let canRequest: Bool
    var isRequesting = false
    var errorMessage: String? = nil
    let onReview: () -> Void
    @ViewBuilder let sources: Sources

    var body: some View {
        CalendarCard(title: "Calendars on this Mac") {
            Button(action: CalendarIntegration.openAccounts) { TranscriberButtonLabel("Manage accounts") }
                .buttonStyle(.transcriber(.secondary, size: .regular))
                .help("Add or remove accounts in macOS Internet Accounts. Changes also affect other apps on this Mac.")
            Button(action: CalendarIntegration.openCalendar) { TranscriberButtonLabel("Open Calendar") }
                .buttonStyle(.transcriber(.secondary, size: .regular))
                .help("Manage local calendars and subscriptions in Apple Calendar.")
        } content: {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                if granted {
                    HStack(spacing: TranscriberTheme.spacing8) {
                        TranscriberIcon(.check, size: TranscriberTheme.glyphSmall)
                            .foregroundStyle(TranscriberTheme.successText)
                            .accessibilityHidden(true)
                        Text("Access granted")
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                } else {
                    TranscriberNotice(
                        style: .warning,
                        message: canRequest
                            ? "Calendar access is off. Allow it to show meetings from calendars on your Mac."
                            : "Calendar access is off in macOS.",
                        actionTitle: canRequest ? "Allow access" : "Review access",
                        actionIsEnabled: !isRequesting,
                        action: onReview
                    )
                }
                if let errorMessage { SettingsNote(errorMessage, tone: .error) }
                if granted { sources }
            }
            .padding(.vertical, CalendarCardMetrics.rowPadding)
        }
    }
}

/// Presets the Calendars settings for a picture. The app never sets one, so its own permission,
/// forms and panels decide what shows.
@MainActor
struct SettingsCalendarRenderState {
    var macAccess = true
    var forms = CalendarEventForms()
    var pendingConsent: CalendarAccount?
    var setupExpanded = false
    /// The section the Jump to section panel is open on.
    var jumpSection: String?
}

private struct SettingsCalendarRenderStateKey: EnvironmentKey {
    static let defaultValue: SettingsCalendarRenderState? = nil
}

extension EnvironmentValues {
    var settingsCalendarRenderState: SettingsCalendarRenderState? {
        get { self[SettingsCalendarRenderStateKey.self] }
        set { self[SettingsCalendarRenderStateKey.self] = newValue }
    }
}

/// Which event form is open in the Calendars section. An open form takes the place of the
/// calendar cards, so one thing is edited at a time and nothing behind it needs to be dimmed.
@MainActor
@Observable
final class CalendarEventForms {
    private(set) var editor: CalendarEventEditorModel?
    private(set) var newEvent: CalendarNewEventModel?

    var isOpen: Bool { editor != nil || newEvent != nil }

    func open(_ editor: CalendarEventEditorModel?, editing: Bool) {
        self.editor = editor
        newEvent = nil
        if editing { editor?.startEditing() }
    }

    func open(_ newEvent: CalendarNewEventModel) {
        self.newEvent = newEvent
        editor = nil
    }

    func close() {
        editor = nil
        newEvent = nil
    }
}

/// The open event form, closing itself once its event is saved, created or deleted.
struct CalendarEventFormCard: View {
    let forms: CalendarEventForms

    var body: some View {
        if let editor = forms.editor {
            CalendarEventPopover(model: editor, dismiss: forms.close, onClose: forms.close, inline: true)
                .onChange(of: editor.didDelete) { _, deleted in
                    if deleted { forms.close() }
                }
        } else if let newEvent = forms.newEvent {
            CalendarNewEventPopover(model: newEvent, dismiss: forms.close, inline: true)
                .onChange(of: newEvent.finished) { _, finished in
                    if finished { forms.close() }
                }
        }
    }
}

/// The next events of the connected accounts. The event opens its details with answering and
/// deleting, and Edit event goes straight to the form.
struct CalendarAccountEvents: View {
    let events: [UnifiedCalendarEvent]
    let onOpen: (UnifiedCalendarEvent, _ editing: Bool) -> Void

    private static let most = 5

    var body: some View {
        // The events stand in a card of their own, on the same inner edges as the rows of every
        // other card. Without events there is no empty outline.
        if !events.isEmpty {
            TranscriberCard(style: .raised, inset: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(events.prefix(Self.most)) { event in row(event) }
                }
                .padding(.horizontal, CalendarCardMetrics.innerPadding)
                .padding(.vertical, CalendarCardMetrics.eventPadding)
            }
        }
    }

    private func detail(_ event: UnifiedCalendarEvent) -> String {
        let when = event.isAllDay ? "\(CalendarEventDateFormatting.day(event.startDate)), all day"
            : Calendar.current.isDateInToday(event.startDate) ? CalendarEventDateFormatting.timeRange(event.startDate, event.endDate)
            : "\(CalendarEventDateFormatting.day(event.startDate)), \(CalendarEventDateFormatting.timeRange(event.startDate, event.endDate))"
        return event.calendarName.map { "\($0) · \(when)" } ?? when
    }

    private func row(_ event: UnifiedCalendarEvent) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            Button { onOpen(event, false) } label: {
                HStack(spacing: TranscriberTheme.spacing10) {
                    TranscriberIcon(.calendarBlank, size: TranscriberTheme.glyphMedium)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                        Text(event.title)
                            .font(TranscriberTheme.body())
                            .foregroundStyle(TranscriberTheme.textPrimary)
                            .lineLimit(1)
                        Text(detail(event))
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.transcriber(.quiet, size: .compact, bordered: false, compresses: false))
            .accessibilityLabel("Event details for \(event.title)")
            Button { onOpen(event, true) } label: { TranscriberButtonLabel("Edit event") }
                .buttonStyle(.transcriber(.secondary, size: .regular))
                .fixedSize()
                .disabled(!event.canModify)
                .accessibilityLabel("Edit \(event.title)")
        }
        .padding(.vertical, CalendarCardMetrics.eventPadding)
    }
}

/// One account: whether its calendars show, who it is, and whether events can be edited on it.
/// Showing a calendar and editing on it are separate choices, so each has its own control.
private struct CalendarAccountRowView: View {
    let account: CalendarAccount
    let isConsented: Bool
    let onSetEnabled: (Bool) -> Void
    let onSetWriteConsent: (Bool) -> Void

    var body: some View {
        CalendarFittedLine(minimum: CalendarCardMetrics.addressWidth) {
            HStack(spacing: TranscriberTheme.spacing12) {
                CalendarCheck(title: "Show", isOn: account.isEnabled) { onSetEnabled(!account.isEnabled) }
                    .fixedSize()
                    .accessibilityLabel("Show \(account.email)")
                    .help(account.isEnabled ? "Hide this account's events" : "Show this account's events")
                Rectangle()
                    .fill(TranscriberTheme.surfaceBorder)
                    .frame(width: TranscriberTheme.hairline, height: CalendarCardMetrics.accountRule)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                    Text(account.email)
                        .font(TranscriberTheme.body())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .help(account.email)
                    Text(account.provider.name)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .lineLimit(1)
                }
            }
        } trailing: {
            if account.provider != .apple {
                HStack(spacing: TranscriberTheme.spacing12) {
                    HStack(spacing: TranscriberTheme.spacing6) {
                        if isConsented {
                            TranscriberIcon(.check, size: TranscriberTheme.glyphSmall)
                                .foregroundStyle(TranscriberTheme.successText)
                                .accessibilityHidden(true)
                        }
                        Text(isConsented ? "Can edit" : "View only")
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                    Button { onSetWriteConsent(!isConsented) } label: {
                        TranscriberButtonLabel(isConsented ? "Make view only" : "Allow editing")
                    }
                    .buttonStyle(.transcriber(.secondary, size: .regular))
                    .accessibilityLabel(isConsented ? "Make \(account.email) view only" : "Allow editing on \(account.email)")
                }
                .fixedSize()
            }
        }
        .padding(.vertical, CalendarCardMetrics.rowPadding)
    }
}

/// A line with something at its far end, as the account rows and the setup have it. When the line
/// cannot keep `minimum` points for its first part, the end part goes under it at the same edge.
private struct CalendarFittedLine<Leading: View, Trailing: View>: View {
    let minimum: CGFloat
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: TranscriberTheme.spacing12) {
                // The ideal width decides whether the line fits, not the length of the text in it.
                leading.frame(minWidth: minimum, idealWidth: minimum, maxWidth: .infinity, alignment: .leading)
                trailing
            }
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                leading
                trailing.frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }
}

// MARK: - CALENDAR CARDS
/// The geometry of the calendar settings cards at actual size.
enum CalendarCardMetrics {
    static var innerPadding: CGFloat { rem(16) }
    static var headerHeight: CGFloat { rem(56) }
    static var rowPadding: CGFloat { rem(14) }
    static var eventPadding: CGFloat { rem(8) }
    static var setupRowHeight: CGFloat { rem(40) }
    private static var showPlateWidth: CGFloat { rem(57) }
    private static var showPlateHeight: CGFloat { rem(16) }
    private static var statusBarWidth: CGFloat { rem(64) }
    private static var statusBarHeight: CGFloat { rem(10) }
    private static var editButtonWidth: CGFloat { rem(104) }
    static var formLabelWidth: CGFloat { rem(112) }
    static var timeWidth: CGFloat { rem(84) }
    static var formLabelGap: CGFloat { TranscriberTheme.spacing8 }
    /// What an account needs before its buttons: Show, the rule and 20 letters of the address.
    static var addressWidth: CGFloat { rem(232) }
    static var accountRule: CGFloat { rem(34) }
    static var setupHintWidth: CGFloat { rem(200) }
    /// Two short dates with "to" between them, and the times with their zone beside All day.
    static var twoDatesWidth: CGFloat { rem(310) }
    static var timeRowWidth: CGFloat { rem(372) }

    /// The stand-in of an account row while the accounts are read: the Show box, the rule and two
    /// lines, then the editing status and its button.
    static func loadingAccountRow(caption: String) -> TranscriberSkeletonRows.Controls {
        .init(plate: CGSize(width: showPlateWidth, height: showPlateHeight), ruleHeight: accountRule,
              trailing: [CGSize(width: statusBarWidth, height: statusBarHeight),
                         CGSize(width: editButtonWidth, height: TranscriberTheme.controlHeight)],
              leadingMinimum: addressWidth, verticalPadding: rowPadding, caption: caption)
    }
}

/// A titled card of the Calendars section: the title with its actions, a rule, then rows.
struct CalendarCard<Actions: View, Content: View>: View {
    let title: String
    @ViewBuilder let actions: () -> Actions
    @ViewBuilder let content: () -> Content

    var body: some View {
        TranscriberCard(style: .raised, inset: 0) {
            cardBody
        }
    }

    private var cardBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            // The buttons go under the title in a card too narrow for both, and under each other
            // where even the two of them do not fit side by side, so the card never pushes its
            // column past the window. Wrapped, they keep the right line the rows end on.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: TranscriberTheme.spacing8) {
                    heading
                    Spacer(minLength: TranscriberTheme.spacing8)
                    actions().fixedSize()
                }
                .frame(height: CalendarCardMetrics.headerHeight)
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    heading
                    HStack(spacing: TranscriberTheme.spacing8) { actions().fixedSize() }
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .padding(.vertical, CalendarCardMetrics.rowPadding)
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    heading
                    VStack(alignment: .trailing, spacing: TranscriberTheme.spacing8) { actions().fixedSize() }
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .padding(.vertical, CalendarCardMetrics.rowPadding)
            }
            CalendarCardRule()
            content()
        }
        .padding(.horizontal, CalendarCardMetrics.innerPadding)
    }

    private var heading: some View {
        Text(title)
            .font(TranscriberTheme.headline())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .fixedSize()
            .accessibilityAddTraits(.isHeader)
    }
}

struct CalendarCardRule: View {
    var body: some View {
        Rectangle()
            .fill(TranscriberTheme.listHairline)
            .frame(height: TranscriberTheme.hairline)
            .accessibilityHidden(true)
    }
}

/// A labelled check box drawn on the design tokens, so a choice reads the same on every card.
struct CalendarCheck: View {
    let title: String
    let isOn: Bool
    /// The calendar's own colour, when the choice is a calendar.
    var dot: Color? = nil
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: TranscriberTheme.spacing8) {
                ZoomedCheckboxStyle.Face(isOn: isOn)
                if let dot {
                    Circle().fill(dot)
                        .frame(width: TranscriberTheme.spacing6, height: TranscriberTheme.spacing6)
                }
                Text(title)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet, size: .compact, extendsHitArea: true))
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }
}

/// One labelled line of a calendar form: the label column, then the control in the rest.
struct CalendarFormRow<Control: View>: View {
    let label: String
    /// The width of the settings form's control column. A row of the form passes it, so its
    /// control starts on the x of the menus and ends on the card's inner edge. An event form
    /// passes none and gives the control the rest of the line.
    var controlColumn: CGFloat? = nil
    /// Words under the line that start where the control does, so the label stays beside the control.
    var note: AnyView? = nil
    @ViewBuilder let control: Control

    var body: some View {
        // The row stands in this stack with or without a note, so a note that comes and goes
        // never rebuilds the fields and drops what is being typed in them.
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            row
            if let note {
                note.padding(.leading, CalendarCardMetrics.formLabelWidth + CalendarCardMetrics.formLabelGap)
            }
        }
    }

    @ViewBuilder private var row: some View {
        if let controlColumn {
            // A card too narrow for the column keeps the label column and the control in the rest.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: CalendarCardMetrics.formLabelGap) {
                    name.frame(minWidth: CalendarCardMetrics.formLabelWidth,
                               idealWidth: CalendarCardMetrics.formLabelWidth,
                               maxWidth: .infinity, alignment: .leading)
                    HStack(spacing: CalendarCardMetrics.formLabelGap) { control }
                        .frame(width: controlColumn)
                }
                line
            }
        } else {
            line
        }
    }

    private var name: some View {
        Text(label)
            .font(TranscriberTheme.callout())
            .foregroundStyle(TranscriberTheme.textPrimary)
    }

    private var line: some View {
        HStack(spacing: CalendarCardMetrics.formLabelGap) {
            name.frame(width: CalendarCardMetrics.formLabelWidth, alignment: .leading)
            control
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
