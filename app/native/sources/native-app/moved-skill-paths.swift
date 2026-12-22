// ───────────────────────────────────────────────────────────────
// MODULE: Moved Skill Paths
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore

// MARK: - MOVED SKILL PATHS
/// The skill moved from the root of its repository into a folder of its own, and settings written
/// before that still name the old place. Only that one move is followed, and only when the old
/// place is empty and the new one holds the file. Any other path stays as the person chose it.
enum MovedSkillPaths {
    static let skillFolderName = "sk-cli--skilled-transcriber"
    private static let hookScript = "scripts/file_new_meeting.py"

    static func hookScript(_ stored: String, fileManager: FileManager = .default) -> String {
        guard !fileManager.fileExists(atPath: stored), let root = repositoryRoot(ofHook: stored) else { return stored }
        let moved = root.appendingPathComponent(skillFolderName).appendingPathComponent(hookScript).path
        return fileManager.fileExists(atPath: moved) ? moved : stored
    }

    static func skillFolder(_ stored: String, fileManager: FileManager = .default) -> String {
        let folder = URL(fileURLWithPath: stored)
        guard !stored.isEmpty, !fileManager.fileExists(atPath: folder.appendingPathComponent("SKILL.md").path) else { return stored }
        let moved = folder.appendingPathComponent(skillFolderName)
        return fileManager.fileExists(atPath: moved.appendingPathComponent("SKILL.md").path) ? moved.path : stored
    }

    /// Until the repository is updated, the filing script at its old place writes to the library of
    /// the earlier app. It takes another library as an argument, so the meeting is filed where it is.
    /// Two jobs that script starts stay undone and report nothing: the notes export goes to a new
    /// folder beside the library, and the summary format calls a command name the app no longer has.
    /// The skill's upgrade note gives the commands that catch up after the folder update.
    static func hookArguments(_ script: String, database: URL) -> [String] {
        guard repositoryRoot(ofHook: script) != nil, let text = try? String(contentsOfFile: script, encoding: .utf8),
              text.contains("Library/Application Support/\(LegacyIdentityTable.supportDirectoryName)\"") else { return [] }
        return ["--db", database.path]
    }

    /// The folder above `scripts/` for the filing script the skill ships, and nil for any other file.
    private static func repositoryRoot(ofHook path: String) -> URL? {
        guard path.hasSuffix("/" + hookScript) else { return nil }
        let root = URL(fileURLWithPath: String(path.dropLast(hookScript.count + 1)), isDirectory: true)
        return root.lastPathComponent == skillFolderName ? nil : root
    }
}
