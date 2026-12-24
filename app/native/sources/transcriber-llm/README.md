---
title: "Pinned LLM.swift wrapper with an independent generation budget"
description: "Pinned LLM.swift wrapper for the local postprocessor with an independent generation budget."
trigger_phrases:
  - "llm.swift wrapper"
  - "pinned llm.swift"
  - "generation budget"
  - "local postprocessor"
version: 1.0.0.0
---

# Pinned LLM.swift wrapper with an independent generation budget

---

## 1. OVERVIEW

Source: [LLM.swift](https://github.com/obra/LLM.swift) at f1e1e11982dbc59662be191b8bed408dfb48e9df,
`Sources/LLM/LLM.swift`. MIT license is copied alongside the source and bundled.

This target depends on the original pinned LLM product to reuse its existing
llama binary and macro modules. It does not copy the XCFramework, alter shared
checkouts, add an external dependency, or change the llama runtime version.
Only the local wrapper is imported by Skilled Transcriber's postprocessor.

---

## 2. GENERATION BUDGET

`generation-limit.patch` records the complete difference from upstream.
`getCompletion(from:maxNewTokens:)` accepts an optional per-request budget.
The core generation loop counts sampling steps after prefill and stops before
sampling beyond that budget, flushing pending text and closing both streams.
EOS/stop-sequence handling remains in place. Zero/negative budgets emit no
new tokens. Nil preserves the existing behavior. Input tokens are excluded.
Every cleanup call sets a budget: 1024 for v12, and twice the dictation for
S1-mini and Qwen Basic Cleanup. A Quill rewrite sets none and may fill the context.

---

## 3. COMPLETION RESULT AND FAILURE HANDLING

`getCompletionResult` pairs text with its stop reason before releasing the
request gate. All cleanup and Quill calls use it, because `respond` hides both
a cut reply and a refused input. Cleanup preserves the original transcript when generation hits
the token/context limit or otherwise fails to complete normally. The wrapper
awaits initial stop-sequence setup before inference, including the first call.
Decode errors and a missing sampler report interruption rather than successful
end-of-sequence, so a partial response cannot pass cleanup's completion guard.
