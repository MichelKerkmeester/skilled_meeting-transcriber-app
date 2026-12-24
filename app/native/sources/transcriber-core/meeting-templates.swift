// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Templates
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. CUSTOM MEETING TEMPLATE
package struct CustomMeetingTemplate: Codable, Equatable, Identifiable, Sendable {
    package let id: String
    package var name: String
    package var prompt: String
    package var icon: String
    package var skeleton: String?
    /// One line that says what the template is for, shown under its name in Chat's skills menu.
    /// Nil on templates saved before the line existed, which fall back to a generic line.
    package var summary: String?
    /// Whether the person wrote the template or imported it from a SKILL.md file.
    package var origin: Origin?

    package enum Origin: String, Codable, Sendable {
        case made
        case imported
    }

    package init(
        id: String = UUID().uuidString,
        name: String,
        prompt: String,
        icon: String = MeetingTemplates.customIconFallback,
        skeleton: String? = nil,
        summary: String? = nil,
        origin: Origin? = nil
    ) {
        self.id = id
        self.name = name
        self.prompt = prompt
        self.icon = MeetingTemplates.normalizedCustomIcon(named: icon)
        self.skeleton = MeetingTemplateSkeletonValidator.normalized(skeleton)
        self.summary = Self.normalizedSummary(summary)
        self.origin = origin
    }

    /// A summary is one trimmed line, and an empty one is no summary at all.
    package static func normalizedSummary(_ raw: String?) -> String? {
        guard let line = raw?.split(whereSeparator: \.isNewline).first?
            .trimmingCharacters(in: .whitespaces), !line.isEmpty else { return nil }
        return String(line.prefix(200))
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case name
        case prompt
        case icon
        case skeleton
        case summary = "description"
        case origin
    }

    package init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        name = try c.decode(String.self, forKey: .name)
        prompt = try c.decode(String.self, forKey: .prompt)
        icon = MeetingTemplates.normalizedCustomIcon(
            named: try c.decodeIfPresent(String.self, forKey: .icon)
        )
        skeleton = MeetingTemplateSkeletonValidator.normalized(
            try c.decodeIfPresent(String.self, forKey: .skeleton)
        )
        // Both fields are optional, so a config written before they existed still loads, and an
        // origin this build does not know reads as unknown rather than failing the whole list.
        summary = Self.normalizedSummary(try? c.decodeIfPresent(String.self, forKey: .summary))
        origin = (try? c.decodeIfPresent(String.self, forKey: .origin)).flatMap { $0.flatMap(Origin.init(rawValue:)) }
    }

    package func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encode(prompt, forKey: .prompt)
        try c.encode(MeetingTemplates.normalizedCustomIcon(named: icon), forKey: .icon)
        if let skeleton {
            try c.encode(skeleton, forKey: .skeleton)
        }
        if let summary {
            try c.encode(summary, forKey: .summary)
        }
        if let origin {
            try c.encode(origin, forKey: .origin)
        }
    }
}

// MARK: - 3. MEETING TEMPLATE SNAPSHOT
package struct MeetingTemplateSnapshot: Equatable, Sendable {
    package init(id: String, name: String, kind: MeetingTemplateKind, prompt: String, skeleton: String? = nil) {
        self.id = id
        self.name = name
        self.kind = kind
        self.prompt = prompt
        self.skeleton = skeleton
    }

    package let id: String
    package let name: String
    package let kind: MeetingTemplateKind
    package let prompt: String
    package let skeleton: String?
}

// MARK: - 4. MEETING TEMPLATE DEFINITION
package struct MeetingTemplateDefinition: Identifiable, Equatable, Sendable {
    package init(id: String, title: String, category: String?, icon: String, kind: MeetingTemplateKind, promptBody: String,
                 skeleton: String? = nil, summary: String? = nil) {
        self.id = id
        self.title = title
        self.category = category
        self.icon = icon
        self.kind = kind
        self.promptBody = promptBody
        self.skeleton = skeleton
        self.summary = summary
    }

    package let id: String
    package let title: String
    package let category: String?
    package let icon: String
    package let kind: MeetingTemplateKind
    package let promptBody: String
    package let skeleton: String?
    /// One line that says what the template produces, for the skills menu and the model's skill list.
    package let summary: String?

    package var snapshot: MeetingTemplateSnapshot {
        MeetingTemplateSnapshot(
            id: id,
            name: title,
            kind: kind,
            prompt: promptBody,
            skeleton: skeleton
        )
    }
}

// MARK: - 5. MEETING TEMPLATES
package enum MeetingTemplates {
    package static let autoID = "auto"
    package static let customIconFallback = "square.and.pencil"

    package struct CustomIconOption: Identifiable, Equatable, Sendable {
        package let symbolName: String
        package let label: String

        package var id: String { symbolName }
    }

    package static let auto = MeetingTemplateDefinition(
        id: autoID,
        title: "Auto",
        category: nil,
        icon: "sparkles",
        kind: .auto,
        promptBody: """
        Use this structure exactly:

        ## Meeting Summary
        A 2-3 sentence overview of what was discussed.

        ## Key Discussion Points
        - Bullet points of the main topics discussed

        ## Decisions Made
        - Bullet points of any decisions reached

        ## Action Items
        - [ ] Bullet points of tasks assigned or agreed upon, with owners if mentioned

        ## Notable Quotes
        - Any important or notable statements, if applicable
        """,
        summary: "The default structure: overview, decisions, action items."
    )

    package static let builtIns: [MeetingTemplateDefinition] = [
        MeetingTemplateDefinition(
            id: "one-to-one",
            title: "One to one",
            category: "Team",
            icon: "person.2.fill",
            kind: .builtin,
            promptBody: """
            Use this structure exactly:

            ## Check-In
            A brief summary of how the conversation opened and the overall tone.

            ## Topics Discussed
            - Main themes raised by either person

            ## Support Needed
            - Blockers, concerns, or asks for help

            ## Commitments
            - [ ] Follow-ups or commitments made by either person

            ## Manager Notes
            - Coaching, feedback, or context that should be remembered
            """,
            skeleton: """
            # {{title}}

            Date: {{date}}
            Attendees: {{attendees}}

            ## Check-In
            {{summary}}

            ## Topics Discussed
            - Main themes raised by either person

            ## Support Needed
            - Blockers, concerns, or asks for help

            ## Commitments
            {{action_items}}

            ## Manager Notes
            - Coaching, feedback, or context that should be remembered
            """,
            summary: "Check-in, updates, feedback and next steps."
        ),
        MeetingTemplateDefinition(
            id: "customer-discovery",
            title: "Customer discovery",
            category: "Commercial",
            icon: "person.crop.circle.badge.questionmark",
            kind: .builtin,
            promptBody: """
            Use this structure exactly:

            ## Customer Context
            - Company, role, or situation if mentioned

            ## Problems and Pain Points
            - Explicit frustrations, blockers, or unmet needs

            ## Current Workflow
            - How they currently solve the problem today

            ## Buying Signals
            - Indicators of urgency, budget, timing, or decision process

            ## Next Steps
            - [ ] Follow-up actions, owners, and dates if mentioned
            """,
            skeleton: """
            # {{title}}

            Date: {{date}}
            Attendees: {{attendees}}

            ## Customer Context
            {{summary}}

            ## Problems and Pain Points
            - Explicit frustrations, blockers, or unmet needs

            ## Current Workflow
            - How they currently solve the problem today

            ## Buying Signals
            - Indicators of urgency, budget, timing, or decision process

            ## Next Steps
            {{action_items}}
            """,
            summary: "The customer's context, pains, workflow and buying signals."
        ),
        MeetingTemplateDefinition(
            id: "hiring",
            title: "Hiring",
            category: "Recruiting",
            icon: "briefcase.fill",
            kind: .builtin,
            promptBody: """
            Use this structure exactly:

            ## Candidate Snapshot
            A concise overview of the candidate and relevant background.

            ## Strengths
            - Positive signals from the conversation

            ## Concerns
            - Risks, gaps, or open questions

            ## Role Fit
            - Why they do or do not fit the role as discussed

            ## Decision and Next Steps
            - [ ] Hiring decision, interview progression, or follow-up items
            """,
            skeleton: """
            # {{title}}

            Date: {{date}}
            Attendees: {{attendees}}

            ## Candidate Snapshot
            {{summary}}

            ## Strengths
            - Positive signals from the conversation

            ## Concerns
            - Risks, gaps, or open questions

            ## Role Fit
            - Why they do or do not fit the role as discussed

            ## Decision and Next Steps
            {{decisions}}
            """,
            summary: "Candidate summary: strengths, concerns and a clear signal."
        ),
        MeetingTemplateDefinition(
            id: "stand-up",
            title: "Stand-up",
            category: "Team",
            icon: "figure.stand",
            kind: .builtin,
            promptBody: """
            Use this structure exactly:

            ## Yesterday
            - Work completed or progress since the last update

            ## Today
            - Planned work or priorities for today

            ## Blockers
            - Risks, delays, or dependencies

            ## Coordination Notes
            - Decisions, asks, or cross-team alignment points
            """,
            skeleton: """
            # {{title}}

            Date: {{date}}
            Attendees: {{attendees}}

            ## Yesterday
            - Work completed or progress since the last update

            ## Today
            {{action_items}}

            ## Blockers
            - Risks, delays, or dependencies

            ## Coordination Notes
            {{decisions}}
            """,
            summary: "Yesterday, today, blockers and who needs to coordinate."
        ),
        MeetingTemplateDefinition(
            id: "weekly-team-meeting",
            title: "Weekly team meeting",
            category: "Team",
            icon: "calendar",
            kind: .builtin,
            promptBody: """
            Use this structure exactly:

            ## Weekly Overview
            A concise summary of the most important updates from the meeting.

            ## Progress Updates
            - Key workstreams and status changes

            ## Decisions
            - Decisions made or confirmed

            ## Risks and Open Questions
            - Issues that need attention or follow-up

            ## Action Items
            - [ ] Tasks, owners, and timing if mentioned
            """,
            skeleton: """
            # {{title}}

            Date: {{date}}
            Attendees: {{attendees}}

            ## Weekly Overview
            {{summary}}

            ## Progress Updates
            - Key workstreams and status changes

            ## Decisions
            {{decisions}}

            ## Risks and Open Questions
            - Issues that need attention or follow-up

            ## Action Items
            {{action_items}}
            """,
            summary: "The week's progress, decisions, risks and action items."
        ),
    ]

    package static let customIconOptions: [CustomIconOption] = [
        CustomIconOption(symbolName: "square.and.pencil", label: "Notes"),
        CustomIconOption(symbolName: "person.2.fill", label: "One to one"),
        CustomIconOption(symbolName: "person.crop.circle.badge.questionmark", label: "Discovery"),
        CustomIconOption(symbolName: "briefcase.fill", label: "Hiring"),
        CustomIconOption(symbolName: "calendar", label: "Weekly"),
        CustomIconOption(symbolName: "figure.stand", label: "Stand-up"),
        CustomIconOption(symbolName: "person.fill.questionmark", label: "Interview"),
        CustomIconOption(symbolName: "person.fill.checkmark", label: "Review"),
        CustomIconOption(symbolName: "building.2.fill", label: "Business"),
        CustomIconOption(symbolName: "chart.line.uptrend.xyaxis", label: "Strategy"),
        CustomIconOption(symbolName: "dollarsign.circle", label: "Sales"),
        CustomIconOption(symbolName: "megaphone.fill", label: "Marketing"),
        CustomIconOption(symbolName: "hammer.fill", label: "Execution"),
        CustomIconOption(symbolName: "shippingbox.fill", label: "Ops"),
        CustomIconOption(symbolName: "doc.text.fill", label: "Docs"),
        CustomIconOption(symbolName: "checklist", label: "Checklist"),
        CustomIconOption(symbolName: "lightbulb.fill", label: "Ideas"),
        CustomIconOption(symbolName: "waveform.path.ecg", label: "Health"),
        CustomIconOption(symbolName: "graduationcap.fill", label: "Learning"),
        CustomIconOption(symbolName: "globe", label: "Global"),
        CustomIconOption(symbolName: "phone.fill", label: "Calls"),
        CustomIconOption(symbolName: "message.fill", label: "Conversation"),
        CustomIconOption(symbolName: "person.3.fill", label: "Team"),
        CustomIconOption(symbolName: "target", label: "Goals"),
        CustomIconOption(symbolName: "flag.fill", label: "Milestones"),
        CustomIconOption(symbolName: "sparkles", label: "Enhanced"),
        CustomIconOption(symbolName: "wand.and.stars", label: "Creative"),
        CustomIconOption(symbolName: "paperplane.fill", label: "Launch"),
        CustomIconOption(symbolName: "gearshape.fill", label: "Systems"),
        CustomIconOption(symbolName: "folder.fill", label: "Projects"),
        CustomIconOption(symbolName: "clock.fill", label: "Clock"),
        CustomIconOption(symbolName: "bolt.fill", label: "Sprint"),
    ]

    package static func normalizedCustomIcon(named icon: String?) -> String {
        let trimmed = icon?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !trimmed.isEmpty else { return customIconFallback }
        // Older configs stored rocket.fill for launch-style templates; remap it for compatibility.
        if trimmed == "rocket.fill" {
            return "paperplane.fill"
        }
        return customIconOptions.contains(where: { $0.symbolName == trimmed }) ? trimmed : customIconFallback
    }

    package static func customDefinition(from customTemplate: CustomMeetingTemplate) -> MeetingTemplateDefinition {
        MeetingTemplateDefinition(
            id: customTemplate.id,
            title: customTemplate.name,
            category: "Custom",
            icon: normalizedCustomIcon(named: customTemplate.icon),
            kind: .custom,
            promptBody: customTemplate.prompt,
            skeleton: customTemplate.skeleton,
            summary: customTemplate.summary
        )
    }

    package static func customDefinitions(from customTemplates: [CustomMeetingTemplate]) -> [MeetingTemplateDefinition] {
        customTemplates.map(customDefinition)
    }

    package static func allDefinitions(customTemplates: [CustomMeetingTemplate]) -> [MeetingTemplateDefinition] {
        [auto] + builtIns + customDefinitions(from: customTemplates)
    }

    package static func resolveDefinition(
        id: String?,
        customTemplates: [CustomMeetingTemplate],
        defaultTemplateID: String? = nil
    ) -> MeetingTemplateDefinition {
        let normalizedID = id?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        // When no explicit template is set, fall back to the configured default
        // template (if any) before the hardcoded Auto backstop.
        let effectiveID: String
        if normalizedID.isEmpty || normalizedID == autoID {
            let normalizedDefault = defaultTemplateID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            effectiveID = normalizedDefault.isEmpty ? autoID : normalizedDefault
        } else {
            effectiveID = normalizedID
        }
        if effectiveID == autoID {
            return auto
        }
        if let builtIn = builtIns.first(where: { $0.id == effectiveID }) {
            return builtIn
        }
        if let custom = customTemplates.first(where: { $0.id == effectiveID }) {
            return customDefinition(from: custom)
        }
        // Configured default may reference a deleted template; fall back to Auto.
        return auto
    }

    package static func resolveExactDefinition(id: String?, customTemplates: [CustomMeetingTemplate]) -> MeetingTemplateDefinition? {
        let normalizedID = id?.trimmingCharacters(in: .whitespacesAndNewlines) ?? autoID
        if normalizedID.isEmpty || normalizedID == autoID {
            return auto
        }
        if let builtIn = builtIns.first(where: { $0.id == normalizedID }) {
            return builtIn
        }
        if let custom = customTemplates.first(where: { $0.id == normalizedID }) {
            return customDefinition(from: custom)
        }
        return nil
    }

    package static func resolveSnapshot(
        id: String?,
        customTemplates: [CustomMeetingTemplate],
        defaultTemplateID: String? = nil
    ) -> MeetingTemplateSnapshot {
        resolveDefinition(id: id, customTemplates: customTemplates, defaultTemplateID: defaultTemplateID).snapshot
    }

    package static func resolveExactSnapshot(id: String?, customTemplates: [CustomMeetingTemplate]) -> MeetingTemplateSnapshot? {
        resolveExactDefinition(id: id, customTemplates: customTemplates)?.snapshot
    }

    package static func snapshot(
        for meeting: MeetingRecord,
        customTemplates: [CustomMeetingTemplate],
        defaultTemplateID: String? = nil
    ) -> MeetingTemplateSnapshot {
        let storedID = meeting.selectedTemplateID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let storedName = meeting.selectedTemplateName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let storedPrompt = meeting.selectedTemplatePrompt?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let storedSkeleton = MeetingTemplateSkeletonValidator.normalized(meeting.selectedTemplateSkeleton)
        let hasStoredTemplate = !storedPrompt.isEmpty || storedSkeleton != nil
        if !storedID.isEmpty, !storedName.isEmpty, hasStoredTemplate {
            return MeetingTemplateSnapshot(
                id: storedID,
                name: storedName,
                kind: meeting.selectedTemplateKind ?? .auto,
                prompt: storedPrompt,
                skeleton: storedSkeleton
            )
        }
        if !storedID.isEmpty, hasStoredTemplate {
            return MeetingTemplateSnapshot(
                id: storedID,
                name: resolveExactSnapshot(id: storedID, customTemplates: customTemplates)?.name ?? "Saved template",
                kind: meeting.selectedTemplateKind ?? .auto,
                prompt: storedPrompt,
                skeleton: storedSkeleton
            )
        }
        return resolveSnapshot(
            id: storedID.isEmpty ? nil : storedID,
            customTemplates: customTemplates,
            defaultTemplateID: defaultTemplateID
        )
    }
}
