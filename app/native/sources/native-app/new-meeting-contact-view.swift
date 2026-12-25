// ───────────────────────────────────────────────────────────────
// MODULE: New Meeting Contact View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import TranscriberCore
import SwiftUI

/// The sheet's copy, pinned so the enablement hint, title and action stay sentence case.
enum NewMeetingContactCopy {
    static let title = "New contact"
    static let detail = "Save this person to Apple Contacts and add them to the meeting."
    static let nameHint = "Enter a first or last name"
    static let emailLabel = "Email (optional)"
    static let save = "Save contact"
    static let cancel = "Cancel"
}

/// The draft and the saving flag a picture of the sheet opens with. Nil in the app, which starts
/// empty and fills the draft from the fields, so a picture passes both.
struct NewContactPreviewState {
    var draft = NewMeetingContactDraft()
    var isSaving = false
}

struct NewMeetingContactView: View {
    let onCreated: (MeetingParticipantDraft) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var draft: NewMeetingContactDraft
    @State private var isSaving: Bool
    @State private var errorMessage: String?
    @State private var isAccessDenied = false
    @FocusState private var focusedField: Field?

    private enum Field {
        case firstName
        case lastName
        case email
    }

    init(previewState: NewContactPreviewState? = nil, onCreated: @escaping (MeetingParticipantDraft) -> Void) {
        self.onCreated = onCreated
        _draft = State(initialValue: previewState?.draft ?? NewMeetingContactDraft())
        _isSaving = State(initialValue: previewState?.isSaving ?? false)
        _errorMessage = State(initialValue: nil)
    }

    var body: some View {
        VStack(spacing: 0) {
            form
                .padding(TranscriberTheme.spacing24)
                .frame(maxWidth: .infinity, alignment: .leading)

            footer
        }
        .frame(width: NewMeetingContactMetrics.sheetWidth)
        .background(TranscriberTheme.backgroundBase)
        .interactiveDismissDisabled(isSaving)
        .onAppear {
            focusedField = .firstName
        }
        .alert("Couldn't Save Contact", isPresented: errorBinding) {
            if isAccessDenied {
                Button("Open System Settings") {
                    openContactsPrivacyPane()
                    errorMessage = nil
                }
            }
            Button("OK", role: .cancel) {
                errorMessage = nil
            }
        } message: {
            Text(errorMessage ?? "The contact could not be saved.")
        }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                Text(NewMeetingContactCopy.title)
                    .font(TranscriberTheme.title2())
                Text(NewMeetingContactCopy.detail)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }

            Grid(alignment: .leading, horizontalSpacing: TranscriberTheme.spacing12, verticalSpacing: TranscriberTheme.spacing12) {
                contactField("First name", text: $draft.givenName, field: .firstName)
                contactField("Last name", text: $draft.familyName, field: .lastName)
                contactField(NewMeetingContactCopy.emailLabel, text: $draft.emailAddress, field: .email)
            }
            .disabled(isSaving)
        }
    }

    private var footer: some View {
        TranscriberSheetFooter(height: 60) {
            if isSaving {
                ProgressView()
                    .transcriberSpinner()
                Text("Saving to Contacts…")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            } else if !draft.canSave {
                Text(NewMeetingContactCopy.nameHint)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: TranscriberTheme.spacing8)

            Button { dismiss() } label: { TranscriberSheetActionLabel(NewMeetingContactCopy.cancel) }
                .buttonStyle(.transcriber(.secondary))
                .keyboardShortcut(.cancelAction)
                .disabled(isSaving)

            Button { save() } label: { TranscriberSheetActionLabel(NewMeetingContactCopy.save) }
                .buttonStyle(.transcriber(.primary))
                .keyboardShortcut(.defaultAction)
                .disabled(!draft.canSave || isSaving)
        }
    }

    private func contactField(_ label: String, text: Binding<String>, field: Field) -> some View {
        GridRow {
            Text(label)
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .frame(width: NewMeetingContactMetrics.labelColumn, alignment: .trailing)
            TextField("", text: text)
                .textFieldStyle(.plain)
                .focused($focusedField, equals: field)
                // The label beside the field names it, so no placeholder says it twice.
                .transcriberField(nil, value: text.wrappedValue, isFocused: focusedField == field,
                                  accessibilityLabel: label)
                .frame(minWidth: NewMeetingContactMetrics.fieldMinimum)
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { presented in
                if !presented {
                    errorMessage = nil
                }
            }
        )
    }

    private func save() {
        guard draft.canSave, !isSaving else { return }
        isSaving = true
        Task { @MainActor in
            defer { isSaving = false }
            do {
                let participant = try await MeetingContactCreator.create(draft)
                dismiss()
                onCreated(participant)
            } catch {
                isAccessDenied = (error as? MeetingContactCreatorError) == .accessDenied
                errorMessage = error.localizedDescription
            }
        }
    }

    private func openContactsPrivacyPane() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Contacts") else {
            return
        }
        NSWorkspace.shared.open(url)
    }
}

// MARK: - SHEET METRICS
private enum NewMeetingContactMetrics {
    static var sheetWidth: CGFloat { rem(430) }
    static var labelColumn: CGFloat { rem(96) }
    static var fieldMinimum: CGFloat { rem(252) }
}
