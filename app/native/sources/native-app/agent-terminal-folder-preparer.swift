// ───────────────────────────────────────────────────────────────
// MODULE: Agent Terminal Folder Preparer
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore

/// Sets up the folder an agent starts in, so `claude`, `opencode` and `pi` each find the
/// Transcriber skill there. The skill is linked and not copied, because its scripts find their
/// library from their own path. Running it again changes nothing it already made, and a file
/// the operator wrote is never replaced.
enum AgentTerminalFolderPreparer {
    enum Failure: Error, Equatable, LocalizedError {
        case skillNotFound(String)
        case folderInsideSkill(String)
        case notAFolder(String)
        case linkedOutside(String)

        var errorDescription: String? {
            switch self {
            case .skillNotFound(let path):
                "The skill folder \(path) holds no SKILL.md. Choose the folder of the \(AppIdentity.displayName) skill."
            case .folderInsideSkill(let path):
                "The agent folder \(path) lies inside the skill folder. Choose a folder outside it."
            case .notAFolder(let path):
                "\(path) is a file, not a folder."
            case .linkedOutside(let path):
                "\(path) is a link, so the setup would write outside the agent folder. Remove the link or choose another folder."
            }
        }
    }

    struct Result: Equatable {
        /// What this run created or replaced, in order. Empty when the folder was already set up.
        let changes: [String]
        var changed: Bool { !changes.isEmpty }
    }

    static let skillName = "sk-cli-skilled-transcriber"
    static let runtimeFolders = [".claude", ".opencode", ".pi"]

    /// Both places a library can be in. The earlier one is left in place by the first-launch copy,
    /// so its meetings need the same protection.
    private static let libraryFolders = [AppIdentity.supportDirectoryName, LegacyIdentityTable.supportDirectoryName]
        .map { "~/Library/Application Support/\($0)" }

    static let agentsGuide = guide(readingRule: """
        Ask the \(AppIdentity.displayName) library for what a task needs through `"$\(AgentTerminalLaunchPlan.commandLineToolVariable)"`, the full path of the `transcriber-cli` in this app, and read only that. Where that variable is empty, use `transcriber-cli`.
        """)

    /// The guide this app wrote before it named its tool by the full path, word for word.
    static let guideWithoutToolPath = guide(readingRule:
        "Ask the \(AppIdentity.displayName) library for what a task needs through `transcriber-cli`, and read only that.")

    private static func guide(readingRule: String) -> String {
        """
        # \(AppIdentity.displayName) agent folder

        This folder is where the \(AppIdentity.displayName) app starts claude, opencode and pi.

        - The \(AppIdentity.displayName) skill is linked into `.claude/skills/`, `.opencode/skills/` and `.pi/skills/` as `\(skillName)`.
        - Do not read, list or open `meeting-notes/`, `local-settings.json` or `config.json` under that skill or in the folder that holds it.
        - \(libraryRule(libraryFolders))
        - \(readingRule)

        """
    }

    /// The guide an earlier build wrote, word for word. A file that still equals it holds nothing of
    /// the person's, so it may be replaced.
    static let earlierAgentsGuide: String = {
        let name = LegacyIdentityTable.displayName
        return """
        # \(name) agent folder

        This folder is where the \(name) app starts claude, opencode and pi.

        - The \(name) skill is linked into `.claude/skills/`, `.opencode/skills/` and `.pi/skills/` as `\(earlierSkillName)`.
        - Do not read, list or open `meeting-notes/`, `local-settings.json` or `config.json` under that skill, and do not read anything under `~/Library/Application Support/\(LegacyIdentityTable.supportDirectoryName)`.
        - Ask the \(name) library for what a task needs through `\(LegacyIdentityTable.token)-cli`, and read only that.

        """
    }()

    private static let earlierSkillName = "sk-\(LegacyIdentityTable.token)-meetings"

    private static func libraryRule(_ folders: [String]) -> String {
        "Do not read, list or open anything under \(folders.map { "`\($0)`" }.joined(separator: " or "))."
    }

    /// Brings the guide of a folder that was set up earlier up to date before an agent starts there.
    /// A file that never named a library folder is the person's own and is left alone.
    static func refreshGuide(in folder: String, fileManager: FileManager = .default) throws {
        let guide = URL(fileURLWithPath: folder).appendingPathComponent("AGENTS.md")
        guard !folder.isEmpty, let text = try? String(contentsOf: guide, encoding: .utf8),
              libraryFolders.contains(where: { barredPaths(in: text).contains($0) }) else { return }
        _ = try completeGuide(guide, fileManager)
    }

    /// The library folders a text already names, whatever follows the name.
    private static func barredPaths(in text: String) -> [String] {
        libraryFolders.filter { folder in
            text.range(of: NSRegularExpression.escapedPattern(for: folder) + "(?![\\w-]| [A-Z])", options: .regularExpression) != nil
        }
    }

    /// Adds the rule for each library folder the file does not name yet. Every line in it stays.
    private static func completeGuide(_ url: URL, _ fileManager: FileManager) throws -> Bool {
        guard exists(url, fileManager), !isLink(url, fileManager) else { return false }
        let text = try String(contentsOf: url, encoding: .utf8)
        if text == earlierAgentsGuide || text == guideWithoutToolPath {
            try Data(agentsGuide.utf8).write(to: url, options: .atomic)
            return true
        }
        let named = barredPaths(in: text)
        let missing = libraryFolders.filter { !named.contains($0) }
        guard !missing.isEmpty else { return false }
        let gap = text.isEmpty || text.hasSuffix("\n") ? "\n" : "\n\n"
        let file = try FileHandle(forWritingTo: url)
        defer { try? file.close() }
        try file.seekToEnd()
        try file.write(contentsOf: Data((gap + "- " + libraryRule(missing) + "\n").utf8))
        return true
    }

    static func prepare(folder: String, skillFolder: String, fileManager: FileManager = .default) throws -> Result {
        let skill = URL(fileURLWithPath: MovedSkillPaths.skillFolder(skillFolder, fileManager: fileManager)).standardizedFileURL
        let agent = URL(fileURLWithPath: folder).standardizedFileURL
        guard fileManager.fileExists(atPath: skill.appendingPathComponent("SKILL.md").path) else {
            throw Failure.skillNotFound(skillFolder)
        }
        guard !isInside(agent, of: skill) else { throw Failure.folderInsideSkill(folder) }
        var isDirectory: ObjCBool = false
        if fileManager.fileExists(atPath: agent.path, isDirectory: &isDirectory), !isDirectory.boolValue {
            throw Failure.notAFolder(folder)
        }
        // Every check comes before the first write, so a refusal leaves the folder as it was.
        for runtime in runtimeFolders {
            for part in [runtime, runtime + "/skills"] {
                let url = agent.appendingPathComponent(part)
                if isLink(url, fileManager) { throw Failure.linkedOutside(url.path) }
            }
        }

        var changes: [String] = []
        if !exists(agent, fileManager) {
            try fileManager.createDirectory(at: agent, withIntermediateDirectories: true)
            changes.append("created the folder")
        }
        for (name, text) in [("AGENTS.md", agentsGuide), ("CLAUDE.md", "@AGENTS.md\n")] {
            if try writeIfAbsent(text, to: agent.appendingPathComponent(name), fileManager) {
                changes.append("wrote \(name)")
            }
        }
        if try completeGuide(agent.appendingPathComponent("AGENTS.md"), fileManager) { changes.append("updated AGENTS.md") }
        for runtime in runtimeFolders {
            let skills = agent.appendingPathComponent(runtime).appendingPathComponent("skills", isDirectory: true)
            try fileManager.createDirectory(at: skills, withIntermediateDirectories: true)
            // A link under the former skill name was made by an earlier set up and leads to the old place.
            let former = skills.appendingPathComponent(earlierSkillName)
            if isLink(former, fileManager), [skill.path, skill.deletingLastPathComponent().path].contains(try fileManager.destinationOfSymbolicLink(atPath: former.path)) {
                try fileManager.removeItem(at: former)
                changes.append("removed \(runtime)/skills/\(earlierSkillName)")
            }
            if let change = try link(skills.appendingPathComponent(skillName), to: skill, fileManager) {
                changes.append("\(change) \(runtime)/skills/\(skillName)")
            }
        }
        return Result(changes: changes)
    }

    private static func exists(_ url: URL, _ fileManager: FileManager) -> Bool {
        (try? fileManager.attributesOfItem(atPath: url.path)) != nil
    }

    private static func isLink(_ url: URL, _ fileManager: FileManager) -> Bool {
        let type = (try? fileManager.attributesOfItem(atPath: url.path))?[.type] as? FileAttributeType
        return type == .typeSymbolicLink
    }

    /// Compares the paths as written and with their links resolved, because a folder that
    /// does not exist yet cannot be resolved and a temporary path may be a link itself.
    private static func isInside(_ folder: URL, of skill: URL) -> Bool {
        func within(_ inner: String, _ outer: String) -> Bool { inner == outer || inner.hasPrefix(outer + "/") }
        return within(folder.path, skill.path)
            || within(folder.resolvingSymlinksInPath().path, skill.resolvingSymlinksInPath().path)
    }

    /// Writes a file that does not exist yet. An existing entry, even a broken link, is kept.
    private static func writeIfAbsent(_ text: String, to url: URL, _ fileManager: FileManager) throws -> Bool {
        guard !exists(url, fileManager) else { return false }
        try Data(text.utf8).write(to: url, options: .withoutOverwriting)
        return true
    }

    /// Returns "linked" or "relinked" when it wrote the link, and nil when the link was right
    /// already or the entry is something the operator made.
    private static func link(_ url: URL, to skill: URL, _ fileManager: FileManager) throws -> String? {
        guard exists(url, fileManager) else {
            try fileManager.createSymbolicLink(at: url, withDestinationURL: skill)
            return "linked"
        }
        guard isLink(url, fileManager) else { return nil }
        if try fileManager.destinationOfSymbolicLink(atPath: url.path) == skill.path { return nil }
        try fileManager.removeItem(at: url)
        try fileManager.createSymbolicLink(at: url, withDestinationURL: skill)
        return "relinked"
    }
}
