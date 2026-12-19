// ───────────────────────────────────────────────────────────────
// MODULE: Chat Model Picker
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The model picker of a chat, built as the Menu panel with a field: models grouped by
// provider, each with its capability badges, filtered as one types. Return chooses a model for
// this chat, Command-Return makes it the default for new chats and Right opens its settings
// page. The sections are pure data, so the keys and the order are testable without a view.
// MARK: - 1. IMPORTS
import Foundation
import MuesliCore
import SwiftUI

// MARK: - 2. PICKER STATE
/// What the picker needs to know about the chat it serves.
struct ChatModelPickerContext {
    let groups: [ChatModelGroup]
    /// The model this chat uses now, as a catalog key.
    let currentKey: String
    /// The model new chats start from, as a catalog key.
    let defaultKey: String
    /// The thinking level in force for this chat.
    let effort: ReasoningEffort?
    /// The creativity set for this chat; nil leaves the provider's default.
    let creativity: ChatCreativity?
}

/// The commands the picker's rows run.
struct ChatModelPickerActions {
    var choose: (ChatModelChoice) -> Void
    var makeDefault: (ChatModelChoice) -> Void
    var setEffort: (ChatModelChoice, ReasoningEffort) -> Void
    var setCreativity: (ChatModelChoice, ChatCreativity?) -> Void
    var openChatSettings: () -> Void
    var connectProvider: () -> Void
}

// MARK: - 3. SECTIONS
enum ChatModelPickerSections {
    static let placeholder = "Search models…"
    static let footer = "↵ Choose for this chat   ⌘↵ Make default for new chats   → Settings"
    static let chooseTitle = "Choose for this chat"
    static let chatSettingsTitle = "Chat settings…"
    static let connectTitle = "Connect a provider…"
    static let makeDefaultTitle = "Make default for new chats"
    static let providerDefaultTitle = "Provider default"
    static let currentLabel = "Current model"

    static func rowID(_ choice: ChatModelChoice) -> String { rowID(modelKey: choice.id) }
    static func rowID(modelKey: String) -> String { "model:" + modelKey }

    /// The model this chat uses now, found in the picker's groups for its pinned header.
    static func currentName(_ context: ChatModelPickerContext) -> String? {
        context.groups.flatMap(\.choices).first { $0.id == context.currentKey }?.name
    }

    /// One section per connected provider, then the chat's own commands.
    static func make(_ context: ChatModelPickerContext, actions: ChatModelPickerActions) -> [MuesliActionSection] {
        var sections = context.groups.map { group in
            MuesliActionSection(id: "provider:" + group.provider.backend, title: group.provider.label,
                                actions: group.choices.map { row($0, context: context, actions: actions) })
        }
        let chatShortcut = ChatPopoverKeys.chatSettings
        sections.append(MuesliActionSection(id: "chat", actions: [
            MuesliAction(id: "chat-settings", title: chatSettingsTitle, symbol: "slider.horizontal.3",
                         shortcut: chatShortcut, perform: actions.openChatSettings),
            MuesliAction(id: "connect", title: connectTitle, symbol: "link", perform: actions.connectProvider),
        ]))
        return sections
    }

    /// One model row: a check when this chat uses it, the provider glyph otherwise, the
    /// first two badges, led by Default on the model new chats start from, Command-Return
    /// to make it that default and a settings page on Right.
    static func row(_ choice: ChatModelChoice, context: ChatModelPickerContext,
                    actions: ChatModelPickerActions) -> MuesliAction {
        let chosen = choice.id == context.currentKey
        var badges = choice.badges
        if choice.id == context.defaultKey { badges.insert(.chatDefault, at: 0) }
        return MuesliAction(
            id: rowID(choice),
            title: choice.name,
            symbol: ChatModelCatalog.glyph(for: choice.provider),
            isChosen: chosen,
            badges: badges.prefix(2).map { MuesliActionBadge(text: $0.label, symbol: $0.symbol) },
            searchTerms: choice.searchTerms,
            alternate: MuesliActionAlternate(title: makeDefaultTitle) { actions.makeDefault(choice) },
            detail: MuesliActionDetail(title: choice.name, sections: settingsPage(choice, context: context, actions: actions)),
            perform: { actions.choose(choice) }
        )
    }

    /// The model settings page: the thinking levels the model has, the creativity steps or the
    /// reason they are off, and the command that makes it the default for new chats.
    static func settingsPage(_ choice: ChatModelChoice, context: ChatModelPickerContext,
                             actions: ChatModelPickerActions) -> [MuesliActionSection] {
        var sections: [MuesliActionSection] = []
        let isCurrent = choice.id == context.currentKey
        let efforts = ReasoningEffortPolicy.selectableEfforts(for: choice.modelID)
        if !efforts.isEmpty {
            let inForce = isCurrent ? ReasoningEffortPolicy.resolvedEffort(for: choice.modelID, preferred: context.effort) : nil
            sections.append(MuesliActionSection(id: "thinking", title: "Thinking", actions: efforts.map { effort in
                MuesliAction(id: "thinking:" + effort.rawValue, title: effort.label,
                             symbol: "brain", isChosen: inForce == effort,
                             perform: { actions.setEffort(choice, effort) })
            }))
        }
        if let reason = ChatCreativityPolicy.unsupportedReason(provider: choice.provider, model: choice.modelID) {
            sections.append(MuesliActionSection(id: "creativity", title: "Creativity", actions: [
                MuesliAction(id: "creativity:off", title: reason, symbol: "slash.circle", isEnabled: false),
            ]))
        } else {
            let steps: [(String, ChatCreativity?)] = [(providerDefaultTitle, nil)] + ChatCreativity.allCases.map { ($0.label, $0) }
            sections.append(MuesliActionSection(id: "creativity", title: "Creativity", actions: steps.map { title, value in
                let chosen = isCurrent && context.creativity == value
                return MuesliAction(id: "creativity:" + (value?.rawValue ?? "default"), title: title,
                                    symbol: "dial.medium", isChosen: chosen,
                                    perform: { actions.setCreativity(choice, value) })
            }))
        }
        sections.append(MuesliActionSection(id: "default", actions: [
            MuesliAction(id: "make-default", title: makeDefaultTitle, symbol: "star",
                         isChosen: choice.id == context.defaultKey, perform: { actions.makeDefault(choice) }),
        ]))
        return sections
    }
}

/// The pinned line above the model picker results: the model this chat uses now stays visible
/// whichever page or filter the results show. This is page-level chat chrome rather than a
/// general design-system component: its copy and layout belong to `ChatModelPickerSections`, and
/// the chat window's model chip and the chat settings inspector are its only two hosts.
struct ChatModelPickerHeader: View {
    let name: String

    var body: some View {
        HStack(spacing: MuesliTheme.spacing8) {
            Text(ChatModelPickerSections.currentLabel)
                .font(MuesliTheme.metadata())
                .foregroundStyle(MuesliTheme.textTertiary)
            Text(name)
                .font(MuesliTheme.captionMedium())
                .foregroundStyle(MuesliTheme.textPrimary)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, MuesliTheme.spacing16)
        .frame(height: rem(28))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(ChatModelPickerSections.currentLabel + ", " + name)
    }
}
