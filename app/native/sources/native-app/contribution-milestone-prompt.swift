// ───────────────────────────────────────────────────────────────
// MODULE: Contribution Milestone Prompt
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. CONTRIBUTION MILESTONE ACTION
enum ContributionMilestoneAction: String, CaseIterable {
    case githubStar = "github_star"
    case buyMeCoffee = "buy_me_coffee"
    case tweetAboutTranscriber = "tweet_about_transcriber"
    case postOnLinkedIn = "post_on_linkedin"

    var supportURL: URL? {
        switch self {
        case .githubStar:
            return URL(string: "https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app")!
        case .buyMeCoffee:
            return URL(string: "https://www.buymeacoffee.com/michelkerkmeester")!
        case .tweetAboutTranscriber, .postOnLinkedIn:
            return nil
        }
    }
}

// MARK: - 3. CONTRIBUTION SOCIAL SHARE
/// The share text of the About page. The milestone moments themselves are achievements now, so this
/// keeps only the word step the share line rounds down to.
enum ContributionSocialShare {
    static let shareURL = AppIdentity.repositoryURL
    static let dictationWordInterval = 1_000

    static func completedWordMilestone(totalWords: Int) -> Int? {
        let clampedTotal = max(totalWords, 0)
        guard clampedTotal >= dictationWordInterval else { return nil }
        return (clampedTotal / dictationWordInterval) * dictationWordInterval
    }

    static func message(wordCount: Int) -> String {
        "I've dictated \(formatCount(wordCount)) words with \(AppIdentity.displayName). It's fast, open source, on-device, and free to use. Try it: \(shareURL.absoluteString)"
    }

    static func tweetURL(wordCount: Int) -> URL {
        var components = URLComponents(string: "https://x.com/intent/tweet")!
        components.queryItems = [
            URLQueryItem(name: "text", value: message(wordCount: wordCount)),
        ]
        return components.url!
    }

    static func linkedInURL(wordCount: Int) -> URL {
        var components = URLComponents(string: "https://www.linkedin.com/feed/")!
        components.queryItems = [
            URLQueryItem(name: "shareActive", value: "true"),
            URLQueryItem(name: "text", value: message(wordCount: wordCount)),
            URLQueryItem(name: "url", value: shareURL.absoluteString),
            URLQueryItem(name: "shareUrl", value: shareURL.absoluteString),
            URLQueryItem(name: "linkOrigin", value: "LI_BADGE"),
        ]
        return components.url!
    }

    /// Grouping locale for milestone counts. Every caller interpolates the result into
    /// fixed English copy, including the share text posted to X and LinkedIn, so the
    /// separator must not follow `Locale.current`: a locale-grouped "31.000" reads as
    /// thirty-one point zero in an English sentence.
    ///
    /// Deliberately `en_US` and not `en_US_POSIX` — the POSIX locale drops grouping
    /// entirely and formats 31000 as "31000".
    static let countGroupingLocale = Locale(identifier: "en_US")

    static func formatCount(_ value: Int) -> String {
        formatCount(value, locale: countGroupingLocale)
    }

    static func formatCount(_ value: Int, locale: Locale) -> String {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }
}
