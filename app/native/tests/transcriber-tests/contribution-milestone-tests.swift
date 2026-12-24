// ───────────────────────────────────────────────────────────────
// MODULE: Contribution Milestone Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

@Suite("ContributionMilestone")
struct ContributionMilestoneTests {

    @Test("milestone counts group for English copy regardless of the user's locale")
    func milestoneCountsGroupForEnglishCopy() {
        // The formatter must honour the locale it is handed rather than silently
        // using Locale.current. On an en_US CI runner, dropping the assignment makes
        // this first expectation fail, which is what keeps the fix from regressing —
        // asserting only the en_US output would pass either way.
        #expect(ContributionSocialShare.formatCount(31_000, locale: Locale(identifier: "nl_NL")) == "31.000")
        #expect(ContributionSocialShare.formatCount(31_000, locale: Locale(identifier: "de_DE")) == "31.000")
        #expect(ContributionSocialShare.formatCount(31_000, locale: Locale(identifier: "en_US")) == "31,000")

        // The default path is pinned to English grouping, so fixed English copy never
        // renders "31.000" and get misread as thirty-one point zero. Note en_US and not
        // en_US_POSIX: the POSIX locale drops grouping entirely and yields "31000".
        #expect(ContributionSocialShare.formatCount(31_000, locale: Locale(identifier: "en_US_POSIX")) == "31000")
        #expect(ContributionSocialShare.formatCount(31_000) == "31,000")
        #expect(ContributionSocialShare.formatCount(1_000) == "1,000")
        #expect(ContributionSocialShare.formatCount(999) == "999")
        #expect(ContributionSocialShare.message(wordCount: 31_000).contains("31,000 words"))
    }

    @Test("share message and URLs include encoded milestone content")
    func shareMessageAndURLs() throws {
        let message = ContributionSocialShare.message(wordCount: 31_000)
        let repository = "https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app"
        #expect(message == "I've dictated 31,000 words with \(AppIdentity.displayName). It's fast, open source, on-device, and free to use. Try it: \(repository)")
        #expect(message.contains(repository))
        #expect(!message.contains("skilled" + "transcriber.com"))

        let tweetURL = ContributionSocialShare.tweetURL(wordCount: 31_000)
        #expect(tweetURL.absoluteString.starts(with: "https://x.com/intent/tweet?text="))
        #expect(tweetURL.absoluteString.contains("31,000"))
        #expect(tweetURL.absoluteString.contains("Try%20it"))

        let linkedInURL = ContributionSocialShare.linkedInURL(wordCount: 31_000)
        let components = try #require(URLComponents(url: linkedInURL, resolvingAgainstBaseURL: false))
        let queryItems = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value ?? "") })
        #expect(components.scheme == "https")
        #expect(components.host == "www.linkedin.com")
        #expect(components.path == "/feed/")
        #expect(queryItems["shareActive"] == "true")
        #expect(queryItems["text"] == message)
        #expect(queryItems["url"] == repository)
        #expect(queryItems["shareUrl"] == repository)
        #expect(queryItems["url"] == AppIdentity.repositoryURLString)
        #expect(queryItems["shareUrl"] == AppIdentity.repositoryURLString)
        #expect(queryItems["linkOrigin"] == "LI_BADGE")
    }

    @Test("sidebar completed word milestone uses latest thousand boundary")
    func completedWordMilestone() {
        #expect(ContributionSocialShare.completedWordMilestone(totalWords: 999) == nil)
        #expect(ContributionSocialShare.completedWordMilestone(totalWords: 1_000) == 1_000)
        #expect(ContributionSocialShare.completedWordMilestone(totalWords: 31_999) == 31_000)
    }
}
