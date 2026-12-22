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

struct NewMeetingContactView: View {
    let onCreated: (MeetingParticipantDraft) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var draft = NewMeetingContactDraft()
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var isAccessDenied = false
    @FocusState private var focusedField: Field?

    private enum Field {
        case firstName
        case lastName
        case email
    }

    var body: some View {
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

            HStack(spacing: TranscriberTheme.spacing12) {
                if isSaving {
                    ProgressView()
                        .controlSize(TranscriberTheme.controlSize(.small))
                    Text("Saving to Contacts…")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                } else if !draft.canSave {
                    Text(NewMeetingContactCopy.nameHint)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }

                Spacer()

                Button(NewMeetingContactCopy.cancel) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button {
                    save()
                } label: {
                    Text(NewMeetingContactCopy.save)
                        .font(TranscriberTheme.captionSemibold())
                        .padding(.horizontal, TranscriberTheme.spacing12)
                        .frame(minHeight: rem(28))
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.transcriber(.primary))
                .disabled(!draft.canSave || isSaving)
            }
        }
        .padding(TranscriberTheme.spacing24)
        .frame(width: rem(430))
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

    private func contactField(_ label: String, text: Binding<String>, field: Field) -> some View {
        GridRow {
            Text(label)
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .frame(width: rem(96), alignment: .trailing)
            TextField("", text: text)
                .textFieldStyle(.plain)
                .focused($focusedField, equals: field)
                .transcriberField(label, value: text.wrappedValue, isFocused: focusedField == field)
                .frame(minWidth: rem(252))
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
