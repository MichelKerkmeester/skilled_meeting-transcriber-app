// ───────────────────────────────────────────────────────────────
// MODULE: Custom Meeting Template Codec
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// Portable import and export support for custom meeting templates. Export writes the version 2
/// envelope, while the decoder also accepts a legacy bare array, a config object holding
/// `custom_meeting_templates`, and version 2 files.
package enum CustomMeetingTemplateCodec {
    package static let formatName = "transcriber-templates"
    package static let currentVersion = 2

    package struct MergeResult: Equatable {
        package let templates: [CustomMeetingTemplate]
        package let addedCount: Int
        package let updatedCount: Int
        package let skippedCount: Int
        /// Existing names of the templates whose prompt, skeleton, icon or description a merge replaced.
        package let updatedNames: [String]
        /// First placeholder validation failure among skipped imported entries.
        package let firstInvalidSkeletonReason: String?

        package init(
            templates: [CustomMeetingTemplate],
            addedCount: Int,
            updatedCount: Int,
            skippedCount: Int,
            updatedNames: [String] = [],
            firstInvalidSkeletonReason: String? = nil
        ) {
            self.templates = templates
            self.addedCount = addedCount
            self.updatedCount = updatedCount
            self.skippedCount = skippedCount
            self.updatedNames = updatedNames
            self.firstInvalidSkeletonReason = firstInvalidSkeletonReason
        }
    }

    /// The templates of one file, and the names of the entries that carry no icon of their own.
    package struct DecodedFile: Sendable {
        package let templates: [CustomMeetingTemplate]
        package let namesWithoutIcon: Set<String>

        package init(templates: [CustomMeetingTemplate], namesWithoutIcon: Set<String> = []) {
            self.templates = templates
            self.namesWithoutIcon = namesWithoutIcon
        }

        fileprivate init(_ entries: [PortableTemplate]) {
            templates = entries.map { makeTemplate(from: $0) }
            namesWithoutIcon = Set(entries.filter { $0.icon == nil }.map { normalizedNameKey($0.name) })
        }
    }

    package enum Error: Swift.Error, Equatable, LocalizedError {
        case invalidFormat
        case unsupportedVersion(Int)

        package var errorDescription: String? {
            switch self {
            case .invalidFormat:
                return "The file is not a valid Skilled Transcriber template list."
            case .unsupportedVersion(let version):
                return "This template file was made with a newer version of Skilled Transcriber (version \(version); this app reads up to version 2)."
            }
        }
    }

    /// Decodes a versioned file, a legacy portable array or an app `config.json` object.
    package static func decode(_ data: Data) throws -> [CustomMeetingTemplate] {
        try decodeFile(data).templates
    }

    /// Like `decode`, and it also says which entries have no icon, so a merge can keep the chosen one.
    package static func decodeFile(_ data: Data) throws -> DecodedFile {
        let decoder = JSONDecoder()

        if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let versionValue = object["version"] {
                guard let version = versionValue as? Int, version >= 1 else {
                    throw Error.invalidFormat
                }
                if let format = object["format"] as? String, format != formatName,
                   format != LegacyIdentityTable.templateFormat {
                    throw Error.invalidFormat
                }
                if version > currentVersion {
                    throw Error.unsupportedVersion(version)
                }
                guard object["templates"] != nil else {
                    throw Error.invalidFormat
                }
                let file = try decoder.decode(VersionedFile.self, from: data)
                return DecodedFile(file.templates)
            }
            if object["custom_meeting_templates"] != nil {
                let config = try decoder.decode(ConfigShape.self, from: data)
                return DecodedFile(config.templates)
            }
        }

        if let portableTemplates = try? decoder.decode([PortableTemplate].self, from: data) {
            return DecodedFile(portableTemplates)
        }

        throw Error.invalidFormat
    }

    /// Encodes the version 2 envelope without app-specific IDs.
    package static func encode(_ templates: [CustomMeetingTemplate]) throws -> Data {
        let file = VersionedEncodedFile(
            format: formatName,
            version: currentVersion,
            templates: templates.map(PortableEncodedTemplate.init)
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        var data = try encoder.encode(file)
        data.append(Data("\n".utf8))
        return data
    }

    /// Merges imported templates into the current list by normalized name.
    /// Existing IDs and names are preserved when an entry is updated.
    /// An entry named in `namesWithoutIcon` keeps the icon the current list has.
    package static func merge(
        _ imported: [CustomMeetingTemplate],
        into existing: [CustomMeetingTemplate],
        namesWithoutIcon: Set<String> = []
    ) -> MergeResult {
        var templates = existing
        var indicesByName: [String: Int] = [:]
        for (index, template) in templates.enumerated() {
            let key = normalizedNameKey(template.name)
            guard !key.isEmpty else { continue }
            // The first match wins, so a re-import of an own export changes nothing.
            if indicesByName[key] == nil {
                indicesByName[key] = index
            }
        }

        var addedCount = 0
        var updatedCount = 0
        var skippedCount = 0
        var seenImportedKeys: Set<String> = []
        var updatedNames: [String] = []
        var firstInvalidSkeletonReason: String?

        for importedTemplate in imported {
            let name = importedTemplate.name.trimmingCharacters(in: .whitespacesAndNewlines)
            let prompt = importedTemplate.prompt.trimmingCharacters(in: .whitespacesAndNewlines)
            let skeleton = normalizedSkeleton(importedTemplate.skeleton)
            guard !name.isEmpty, !prompt.isEmpty || skeleton != nil else {
                skippedCount += 1
                continue
            }
            if let skeleton {
                let diagnostics = MeetingTemplateSkeletonValidator.validate(skeleton)
                guard diagnostics.isEmpty else {
                    skippedCount += 1
                    if firstInvalidSkeletonReason == nil {
                        firstInvalidSkeletonReason = MeetingTemplateSkeletonValidator.firstMessage(diagnostics)
                    }
                    continue
                }
            }

            let key = normalizedNameKey(name)
            // The first entry wins, so a name repeated in one file changes nothing.
            guard seenImportedKeys.insert(key).inserted else {
                skippedCount += 1
                continue
            }

            if let index = indicesByName[key] {
                let template = templates[index]
                let icon = namesWithoutIcon.contains(key) ? template.icon : importedTemplate.icon
                if template.prompt == importedTemplate.prompt
                    && template.icon == icon
                    && template.skeleton == skeleton
                    && (importedTemplate.summary == nil || template.summary == importedTemplate.summary) {
                    skippedCount += 1
                } else {
                    // A file without a description keeps the one the person already wrote.
                    templates[index] = CustomMeetingTemplate(
                        id: template.id,
                        name: template.name,
                        prompt: importedTemplate.prompt,
                        icon: icon,
                        skeleton: skeleton,
                        summary: importedTemplate.summary ?? template.summary,
                        origin: template.origin
                    )
                    updatedNames.append(template.name)
                    updatedCount += 1
                }
            } else {
                indicesByName[key] = templates.count
                // Imported files carry no usable identity, so a new entry receives a fresh ID.
                templates.append(
                    CustomMeetingTemplate(
                        name: name,
                        prompt: importedTemplate.prompt,
                        icon: importedTemplate.icon,
                        skeleton: skeleton,
                        summary: importedTemplate.summary,
                        origin: importedTemplate.origin
                    )
                )
                addedCount += 1
            }
        }

        // Names follow the imported file, so a message reads in the order that file lists.
        return MergeResult(
            templates: templates,
            addedCount: addedCount,
            updatedCount: updatedCount,
            skippedCount: skippedCount,
            updatedNames: updatedNames,
            firstInvalidSkeletonReason: firstInvalidSkeletonReason
        )
    }

    private struct VersionedFile: Decodable {
        let format: String?
        let version: Int
        let templates: [PortableTemplate]
    }

    private struct VersionedEncodedFile: Encodable {
        let format: String
        let version: Int
        let templates: [PortableEncodedTemplate]
    }

    private struct ConfigShape: Decodable {
        let templates: [PortableTemplate]

        enum CodingKeys: String, CodingKey {
            case templates = "custom_meeting_templates"
        }
    }

    fileprivate struct PortableTemplate: Decodable {
        let name: String
        let prompt: String
        let icon: String?
        let skeleton: String?
        let description: String?

        enum CodingKeys: String, CodingKey {
            case name
            case prompt
            case icon
            case skeleton
            case description
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            name = try container.decode(String.self, forKey: .name)
            icon = try container.decodeIfPresent(String.self, forKey: .icon)
            skeleton = try container.decodeIfPresent(String.self, forKey: .skeleton)
            // Older files have none, and a description that is no text never fails the file.
            description = try? container.decodeIfPresent(String.self, forKey: .description)
            if let prompt = try container.decodeIfPresent(String.self, forKey: .prompt) {
                self.prompt = prompt
            } else if MeetingTemplateSkeletonValidator.normalized(skeleton) != nil {
                prompt = ""
            } else {
                throw DecodingError.keyNotFound(
                    CodingKeys.prompt,
                    DecodingError.Context(
                        codingPath: container.codingPath,
                        debugDescription: "A template needs a prompt or a skeleton."
                    )
                )
            }
        }
    }

    private struct PortableEncodedTemplate: Encodable {
        let name: String
        let prompt: String
        let icon: String
        let skeleton: String?
        let description: String?

        init(_ template: CustomMeetingTemplate) {
            self.name = template.name
            self.prompt = template.prompt
            self.icon = template.icon
            self.skeleton = MeetingTemplateSkeletonValidator.normalized(template.skeleton)
            self.description = CustomMeetingTemplate.normalizedSummary(template.summary)
        }
    }

    fileprivate static func makeTemplate(from entry: PortableTemplate) -> CustomMeetingTemplate {
        CustomMeetingTemplate(
            name: entry.name,
            prompt: entry.prompt,
            icon: entry.icon ?? MeetingTemplates.customIconFallback,
            skeleton: entry.skeleton,
            summary: entry.description
        )
    }

    private static func normalizedSkeleton(_ skeleton: String?) -> String? {
        guard let skeleton = MeetingTemplateSkeletonValidator.normalized(skeleton) else { return nil }
        let trimmed = skeleton.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    fileprivate static func normalizedNameKey(_ name: String) -> String {
        name
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
    }
}
