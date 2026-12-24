// ───────────────────────────────────────────────────────────────
// MODULE: Overlay Theme Codec
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/ThemeSharing.swift lines 8-363
import Foundation
import TranscriberCore

/// A `.veiltheme` file: the style as JSON, with the theme's name and format version. An
/// embedded picture field from a Veil file is tolerated and ignored until overlay artwork owns
/// background images.
struct ThemeFile: Codable, Equatable, Sendable {
    var format: Int = 1
    var name: String
    var style: ThemeStyle
    var image: String? = nil
}

/// Reading and writing `.veiltheme` files and `veil://theme` links, local only. Decoding never
/// fetches, stores or sends anything. A light theme is refused because the app is dark only.
enum ThemeSharing {
    static let formatVersion = 1
    static let fileTypeExtension = "veiltheme"
    static let maxFileBytes = 4_000_000
    static let maxLinkBytes = 48_000

    enum Failure: LocalizedError, Equatable {
        case unreadable, newerVersion, tooBig, lightTheme

        var errorDescription: String? {
            switch self {
            case .unreadable: return "That isn't a Veil theme file."
            case .newerVersion: return "That theme was made by a newer version of Veil."
            case .tooBig: return "That theme file is too big."
            case .lightTheme: return "Light themes are not supported. \(AppIdentity.displayName) is dark only."
            }
        }
    }

    /// The theme as a `.veiltheme` file. Nil for a light style or a name the encoder cannot
    /// write. The bytes are deterministic: sorted keys and pretty printed.
    static func fileData(name: String, style: ThemeStyle) -> Data? {
        let clean = style.sanitised()
        guard !clean.isLight else { return nil }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = String((trimmed.isEmpty ? "Imported theme" : trimmed).prefix(40))
        return try? encoder.encode(ThemeFile(format: formatVersion, name: finalName, style: clean, image: nil))
    }

    /// Reads a `.veiltheme` file and returns its name and sanitised style. Every failure throws
    /// a `Failure` with a plain reason.
    static func read(_ data: Data) throws -> (name: String, style: ThemeStyle) {
        guard data.count <= maxFileBytes else { throw Failure.tooBig }
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let styleJSON = root["style"] as? [String: Any]
        else { throw Failure.unreadable }
        if let rawFormat = root["format"] {
            guard let number = rawFormat as? NSNumber,
                  CFGetTypeID(number) != CFBooleanGetTypeID(),
                  let format = rawFormat as? Int
            else { throw Failure.unreadable }
            if format > formatVersion { throw Failure.newerVersion }
        }
        guard let style = ThemeStyle.lenient(styleJSON) else { throw Failure.unreadable }
        guard !style.isLight else { throw Failure.lightTheme }
        let raw = (root["name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return (String((raw.isEmpty ? "Imported theme" : raw).prefix(40)), style)
    }

    /// A `veil://theme?d=...` link with the style, no image, to stay short.
    static func link(name: String, style: ThemeStyle) -> URL? {
        let clean = style.sanitised()
        guard !clean.isLight else { return nil }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = String((trimmed.isEmpty ? "Imported theme" : trimmed).prefix(40))
        guard let json = try? JSONEncoder().encode(ThemeFile(format: formatVersion, name: finalName, style: clean, image: nil))
        else { return nil }
        let base64 = json.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        guard base64.count <= maxLinkBytes else { return nil }
        var components = URLComponents()
        components.scheme = "veil"
        components.host = "theme"
        components.queryItems = [URLQueryItem(name: "d", value: base64)]
        return components.url
    }

    /// Reads a `veil://theme?d=...` link. Any other scheme or a malformed payload is refused.
    static func read(link url: URL) throws -> (name: String, style: ThemeStyle) {
        guard url.scheme == "veil", url.host == "theme",
              var base64 = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                  .queryItems?.first(where: { $0.name == "d" })?.value,
              !base64.isEmpty, base64.count <= maxLinkBytes
        else { throw Failure.unreadable }
        base64 = base64.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        base64 += String(repeating: "=", count: (4 - base64.count % 4) % 4)
        guard let data = Data(base64Encoded: base64) else { throw Failure.unreadable }
        return try read(data)
    }
}
