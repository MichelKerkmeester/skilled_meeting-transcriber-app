// ───────────────────────────────────────────────────────────────
// MODULE: Local Cleanup Stop Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Testing
@testable import TranscriberApp
@testable import TranscriberLLM

/// S1-mini and Qwen Basic Cleanup once kept a cut reply, and a dictation that
/// did not fit at all came back empty, was not saved and lost its recording.
@Suite("Local cleanup stop reasons")
struct LocalCleanupStopTests {
    @Test("a cut reply and a refused input keep the raw words", arguments: [true, false])
    func unfinishedLocalRepliesAreRefused(isS1Mini: Bool) throws {
        let format: PostProcessorOption.InputFormat = isS1Mini ? .s1Mini : .configurable
        let input = "please send the report tomorrow and call the office after lunch"
        // The input that did not fit once arrived as `...`, which S1-mini reads as correct.
        for (raw, reason) in [("Please send the report", CompletionStopReason.contextLimit),
                              ("Please send the report", .tokenLimit), ("Please send the report", .interrupted),
                              ("", .inputRejected), ("...", .inputRejected), ("LLM is being used", .busy)] {
            #expect(throws: Qwen3PostProcessorError.self) {
                try Qwen3PostProcessorOutputCleaner.acceptedText(
                    raw: raw, input: input, inputFormat: format, stopReason: reason)
            }
        }
        #expect(try Qwen3PostProcessorOutputCleaner.acceptedText(
            raw: "Please send the report tomorrow and call the office after lunch.", input: input,
            inputFormat: format, stopReason: .endOfSequence)
            == "Please send the report tomorrow and call the office after lunch.")
    }

    @Test("only S1-mini may finish with an empty reply")
    func finishedEmptyReply() throws {
        #expect(try Qwen3PostProcessorOutputCleaner.acceptedText(
            raw: "", input: "um uh", inputFormat: .s1Mini, stopReason: .endOfSequence) == "")
        #expect(throws: Qwen3PostProcessorError.self) {
            try Qwen3PostProcessorOutputCleaner.acceptedText(
                raw: "", input: "um uh", inputFormat: .configurable, stopReason: .endOfSequence)
        }
    }

    @Test("the reply budget follows the dictation")
    func localReplyBudget() {
        #expect(Qwen3PostProcessorConfig.outputTokenBudget(inputTokens: 3) == 256)
        #expect(Qwen3PostProcessorConfig.outputTokenBudget(inputTokens: 1_000) == 2_000)
        #expect(Qwen3PostProcessorConfig.maxContextTokens == 4_096)
    }
}
