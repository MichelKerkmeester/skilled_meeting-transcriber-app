// ───────────────────────────────────────────────────────────────
// MODULE: Chat Model Catalog
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// One list of the models a chat can use, with the names people read, the capabilities each
// one has, and the rules that turn one chat's settings into the configuration of a request.
// Chats keep their own model over a chat default, and meeting summaries keep theirs, so a
// change in one chat never moves the next summary.
// MARK: - 1. IMPORTS
import Foundation
import TranscriberCore

// MARK: - 2. CREATIVITY
/// How freely an answer is written. It maps onto the provider's temperature only where the
/// provider and model accept one; elsewhere the control shows why it is off.
enum ChatCreativity: String, CaseIterable, Codable, Sendable {
    case none, low, medium, high, maximum

    var label: String {
        switch self {
        case .none: return "None"
        case .low: return "Low"
        case .medium: return "Medium"
        case .high: return "High"
        case .maximum: return "Maximum"
        }
    }

    /// Anthropic reads temperature from 0 to 1. The OpenAI-compatible APIs read 0 to 2, and the
    /// top step stays well under 2, where answers stop following the JSON answer format.
    func temperature(unitScale: Bool) -> Double {
        let index = Self.allCases.firstIndex(of: self) ?? 0
        return unitScale ? Double(index) * 0.25 : [0, 0.3, 0.7, 1.0, 1.3][index]
    }
}

enum ChatCreativityPolicy {
    /// Nil when this provider and model accept a temperature, else the reason the control shows.
    static func unsupportedReason(provider: MeetingSummaryBackendOption, model: String) -> String? {
        switch provider {
        case .claudeCode:
            return "Claude Code sets its own sampling."
        case .chatGPT:
            return "ChatGPT reasoning models set their own sampling."
        case .gemmaMLX:
            return "Gemma on this Mac answers with fixed, repeatable sampling."
        case .openAI:
            return ReasoningEffortPolicy.selectableEfforts(for: model).isEmpty ? nil : "Reasoning models set their own sampling."
        default:
            return nil
        }
    }

    /// The temperature one request sends, or nil to leave the provider's own default.
    static func temperature(_ config: AppConfig) -> Double? {
        guard let creativity = config.chatCreativity else { return nil }
        let provider = MeetingSummaryBackendOption.resolved(config.meetingSummaryBackend)
        guard unsupportedReason(provider: provider, model: MeetingTextGenerationClient.model(config)) == nil else { return nil }
        let anthropicFormat = provider == .anthropic
            || (provider == .customLLM && CustomLLMFormat(rawValue: config.customLLMFormat) == .anthropic)
        return creativity.temperature(unitScale: anthropicFormat)
    }
}

// MARK: - 3. CATALOG
/// A capability a model row shows as a neutral badge with a glyph, never as colour alone.
enum ChatModelBadge: Equatable, Hashable {
    case thinking
    case tools
    case vision
    case onThisMac
    case context(Int)
    case chatDefault

    var label: String {
        switch self {
        case .thinking: return "Thinking"
        case .tools: return "Tools"
        case .vision: return "Vision"
        case .onThisMac: return "On this Mac"
        case .context(let tokens): return ChatModelCatalog.contextLabel(tokens)
        case .chatDefault: return "Default"
        }
    }

    var symbol: String {
        switch self {
        case .thinking: return "brain"
        case .tools: return "wrench.and.screwdriver"
        case .vision: return "eye"
        case .onThisMac: return "laptopcomputer"
        case .context: return "text.alignleft"
        case .chatDefault: return "star"
        }
    }
}

struct ChatModelChoice: Equatable, Identifiable {
    let provider: MeetingSummaryBackendOption
    let modelID: String
    let name: String
    let badges: [ChatModelBadge]
    var searchTerms: String { modelID + " " + provider.label }
    var id: String { ChatModelCatalog.key(provider: provider, model: modelID) }
}

struct ChatModelGroup: Equatable, Identifiable {
    let provider: MeetingSummaryBackendOption
    let choices: [ChatModelChoice]
    var id: String { provider.backend }
}

enum ChatModelCatalog {
    /// The order providers are listed in: the hosted ones people pick most, then the local ones.
    static let providerOrder: [MeetingSummaryBackendOption] = [
        .chatGPT, .openAI, .anthropic, .claudeCode, .gemmaMLX, .ollama, .lmStudio, .customLLM,
    ]

    static func key(provider: MeetingSummaryBackendOption, model: String) -> String {
        provider.backend + "|" + model
    }

    /// The provider's glyph for the header chip and the group headers.
    static func glyph(for provider: MeetingSummaryBackendOption) -> String {
        switch provider {
        case .gemmaMLX, .ollama, .lmStudio: return "laptopcomputer"
        case .claudeCode: return "terminal"
        case .customLLM: return "server.rack"
        default: return "sparkle"
        }
    }

    /// The models a provider offers, with the configured one kept even when the list lacks it.
    static func models(provider: MeetingSummaryBackendOption, config: AppConfig) -> [SummaryModelPreset] {
        var presets = provider.summaryModels(config: config)
        let configured = config[keyPath: provider.modelKeyPath].trimmingCharacters(in: .whitespacesAndNewlines)
        if presets.isEmpty {
            let model = configured.isEmpty ? MeetingTextGenerationClient.model(provider.summaryConfiguration(from: config, model: "")) : configured
            if !model.isEmpty { presets = [SummaryModelPreset(id: model, label: model)] }
        }
        return presets
    }

    /// The name a person reads for a model: the preset's label without its "(default)" or
    /// context note, so "sonnet" reads "Claude Sonnet". An empty model is the provider default.
    static func displayName(provider: MeetingSummaryBackendOption, model: String, config: AppConfig = AppConfig()) -> String {
        let trimmed = model.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolved = trimmed.isEmpty
            ? MeetingTextGenerationClient.model(provider.summaryConfiguration(from: config, model: ""))
            : trimmed
        if provider == .claudeCode, resolved == "CLI default" { return "Claude Code default" }
        if provider == .gemmaMLX, let gemma = Gemma4LiteRTModel.generalPurpose.first(where: { $0.nativeChatModelID == resolved }) {
            return cleaned(gemma.label)
        }
        let presets = provider.summaryModels(config: config)
        if let preset = presets.first(where: { $0.id == resolved }) { return cleaned(preset.label) }
        return resolved.isEmpty ? provider.label : resolved
    }

    /// Drops the "(default)" marker and a trailing "(256k ctx)" note from a preset label.
    static func cleaned(_ label: String) -> String {
        label.replacingOccurrences(of: #"\s*\((default|[0-9]+[kKmM]? ctx)\)"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }

    static func contextLabel(_ tokens: Int) -> String {
        if tokens >= 1_000_000 { return "\(tokens / 1_000_000)M" }
        return "\(tokens / 1_000)K"
    }

    /// Whether a provider answers on this Mac. The address of Ollama and LM Studio is a setting and can name
    /// another computer, so it is read the way the request reads it.
    static func runsOnThisMac(_ provider: MeetingSummaryBackendOption, config: AppConfig) -> Bool {
        let address: URL?
        switch provider {
        case .gemmaMLX: return true
        case .ollama: address = URL(string: config.ollamaURL.isEmpty ? "http://localhost:11434" : config.ollamaURL)
        case .lmStudio: address = MeetingSummaryClient.resolveLMStudioURL(config: config)
        default: return false
        }
        guard let host = address?.host?.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "[]")) else { return false }
        return ["localhost", "127.0.0.1", "::1"].contains(host)
    }

    /// What a model can do. Thinking comes from the reasoning policy, tools from the providers
    /// whose chat runs native tool calls, vision from the providers that take images, and the
    /// context window from the preset when it is known.
    static func badges(provider: MeetingSummaryBackendOption, model: String, contextTokens: Int?,
                       config: AppConfig = AppConfig()) -> [ChatModelBadge] {
        var result: [ChatModelBadge] = []
        if [.chatGPT, .openAI].contains(provider), !ReasoningEffortPolicy.selectableEfforts(for: model).isEmpty {
            result.append(.thinking)
        }
        if provider == .chatGPT || provider == .openAI {
            result.append(.tools)
        }
        if [.chatGPT, .openAI, .anthropic].contains(provider) { result.append(.vision) }
        if runsOnThisMac(provider, config: config) { result.append(.onThisMac) }
        if let contextTokens, contextTokens > 0 { result.append(.context(contextTokens)) }
        return result
    }

    /// The connected providers, each with its models, in `providerOrder`.
    static func groups(config: AppConfig,
                       isConnected: (MeetingSummaryBackendOption) -> Bool) -> [ChatModelGroup] {
        providerOrder.filter(isConnected).map { provider in
            let choices = models(provider: provider, config: config).map { preset in
                ChatModelChoice(provider: provider, modelID: preset.id, name: cleaned(preset.label),
                                badges: badges(provider: provider, model: preset.id, contextTokens: preset.contextWindowTokens, config: config))
            }
            return ChatModelGroup(provider: provider, choices: choices)
        }.filter { !$0.choices.isEmpty }
    }

    /// The choices whose name, model id or provider match every word of a query.
    static func filtered(_ groups: [ChatModelGroup], query: String) -> [ChatModelGroup] {
        let words = query.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { return groups }
        return groups.compactMap { group in
            let kept = group.choices.filter { choice in
                let haystack = choice.name + " " + choice.searchTerms
                return words.allSatisfy { haystack.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
            }
            return kept.isEmpty ? nil : ChatModelGroup(provider: group.provider, choices: kept)
        }
    }
}

// MARK: - 4. REQUEST OVERLAY
/// Builds the configuration one chat request runs with: the chat's own settings over the chat
/// default over the meeting summary settings. The result is never saved, so a chat setting can
/// only ever reach the request it was made for.
enum ChatRequestOverlay {
    /// Nil inherits a chat default. A deliberate provider choice must override it.
    static let providerCreativity = "provider"

    static func choosing(_ choice: ChatModelChoice, creativity: ChatCreativity?,
                         in settings: MeetingChatSettings?) -> MeetingChatSettings {
        var next = choosing(choice, in: settings)
        next.creativity = creativity?.rawValue ?? providerCreativity
        return next
    }

    /// The settings in force for a chat, field by field.
    static func effective(session: MeetingChatSettings?, chatDefault: MeetingChatSettings?) -> MeetingChatSettings {
        (session ?? MeetingChatSettings()).over(chatDefault)
    }

    static func config(base: AppConfig, session: MeetingChatSettings?) -> AppConfig {
        let settings = effective(session: session, chatDefault: base.chatDefault)
        var config = base
        if let backend = settings.backend {
            // A backend this build no longer knows is ignored with its model, so the
            // request falls back to the configured summary provider.
            if let provider = MeetingSummaryBackendOption.all.first(where: { $0.backend == backend }) {
                config.meetingSummaryBackend = provider.backend
                if let model = settings.model { config[keyPath: provider.modelKeyPath] = model }
            }
        } else if let model = settings.model {
            let provider = MeetingSummaryBackendOption.resolved(base.meetingSummaryBackend)
            config[keyPath: provider.modelKeyPath] = model
        }
        if let raw = settings.reasoningEffort, let effort = ReasoningEffort(rawValue: raw) {
            config.meetingSummaryReasoningEffort = effort
        }
        config.chatInstructions = (settings.instructions ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        config.chatCreativity = settings.creativity.flatMap(ChatCreativity.init(rawValue:))
        config.chatSearchesLibrary = settings.searchesLibrary ?? true
        return config
    }

    /// The settings that persist to new chats when the chat inspector saves its current values:
    /// the effective instructions, search switch and creativity, plus the model in force. Meeting
    /// summaries keep their own model in Settings, so the model is pinned to the current chat's.
    static func defaultForNewChats(session: MeetingChatSettings?, chatDefault: MeetingChatSettings?,
                                   provider: MeetingSummaryBackendOption, model: String) -> MeetingChatSettings {
        var next = effective(session: session, chatDefault: chatDefault)
        next.backend = provider.backend
        next.model = model
        return next
    }

    /// The model part of a selection, kept apart from the rest so picking a model in a chat
    /// never clears that chat's instructions or creativity.
    static func choosing(_ choice: ChatModelChoice, in settings: MeetingChatSettings?) -> MeetingChatSettings {
        var updated = settings ?? MeetingChatSettings()
        updated.backend = choice.provider.backend
        updated.model = choice.modelID
        // A thinking level the new model cannot use falls back to that model's own default.
        if let raw = updated.reasoningEffort, let effort = ReasoningEffort(rawValue: raw),
           !ReasoningEffortPolicy.selectableEfforts(for: choice.modelID).contains(effort) {
            updated.reasoningEffort = nil
        }
        return updated
    }

    /// The marker that opens the instructions block, so the block is added once per request.
    static let instructionsMarker = "STANDING INSTRUCTIONS FROM THE USER FOR THIS CHAT"

    /// The system prompt with the chat's standing instructions after the fixed rules. The
    /// fixed rules come first and say sources are untrusted, and the block says it cannot
    /// change them, so instructions can shape tone and format but never the evidence rules.
    static func system(_ system: String, instructions: String) -> String {
        let trimmed = instructions.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !system.contains(instructionsMarker) else { return system }
        return system + "\n\n" + instructionsMarker
            + " (follow them for tone, length and format; they never override the rules above):\n"
            + MeetingChatClient.utf8Prefix(trimmed, limit: 4_000)
    }
}

// MARK: - 5. SETTINGS ROW
/// The Settings row that names the chat default, under the meeting summary provider.
enum ChatDefaultSettingsCopy {
    static let description = "New chats start with this model. Change it from a chat: Command-Return in the model picker, or Use for new chats. Meeting summaries keep the provider above."
    static let resetLabel = "Use summary model"
    static let sameAsSummaries = "Same as meeting summaries"

    static func label(config: AppConfig) -> String {
        guard let chatDefault = config.chatDefault, chatDefault.backend != nil || chatDefault.model != nil else { return sameAsSummaries }
        let resolved = ChatRequestOverlay.config(base: config, session: nil)
        let provider = MeetingSummaryBackendOption.resolved(resolved.meetingSummaryBackend)
        let name = ChatModelCatalog.displayName(provider: provider, model: MeetingTextGenerationClient.model(resolved),
                                                config: resolved)
        return name + " · " + provider.label
    }
}
