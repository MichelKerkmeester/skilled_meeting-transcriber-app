---
title: "Skilled Transcriber Swift Rules"
description: "Skilled Transcriber-specific Swift, Objective-C, C, shell and Python conventions: headers, comment rules, section dividers and kebab-case names, with generic Swift delegated to sk-code-skilled."
trigger_phrases:
  - "skilled transcriber swift rules"
  - "Skilled Transcriber swift header and comment rules"
  - "kebab case swift file names"
  - "swift section dividers"
importance_tier: important
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Swift Rules

Open this for the app fork's own Swift, Objective-C, C, shell and Python conventions. Generic Swift style, quality, concurrency and SwiftUI state standards live in the shared `sk-code-skilled` surface from 075 Track A.

---

## 1. OVERVIEW

### Purpose

Hold the Skilled Transcriber-specific rules that sit above generic Swift: the three-line header, numbered dividers, comment rules, language header forms, kebab-case names and the rules that never change during a comment-only pass.

### When to Use

- Adding or changing a Swift, Objective-C, C, shell or Python file under `app/` or `scripts/`.
- Converting a source file to the fork conventions.
- Checking a diff against the convention checker.

### Source and Shared Surface

- Distilled from `references/code-conventions.md` lines 57-329 at commit `2a15bfa9`, before that file became a pointer.
- Generic Swift style, quality standards, SwiftUI state and concurrency: the shared `sk-code-skilled` Swift reference under `.skilled/skills/sk-code/sk-code-skilled/references/swift/` and its `assets/checklists/swift-checklist.md` when 075 Track A is present.
- Generic Python and shell standards: `sk-code-skilled` `references/python/` and `references/shell/`.
- Mechanical counter: `scripts/checks/convention_check.py` with exclusions in `scripts/checks/exclusions.txt`.

---

## 2. HEADER

Every Swift file opens with three comment lines.

```swift
// ───────────────────────────────────────────────────────────────
// MODULE: Custom Word Matcher
// ───────────────────────────────────────────────────────────────
```

- Lines 1 and 3 are `// ` and 63 times the character `─` (U+2500). Copy them byte for byte. Shell and Python use `# ` and the same 63 characters.
- Line 2 is `// MODULE: ` and the file name.
- `Package.swift` keeps `// swift-tools-version...` as line 1. Its header is lines 2 to 4.
- A license comment, provenance line or import that stood at the top follows directly below the header, byte-identical, with no blank line added or removed.
- The header name comes from the file stem: split at `+`, split at `-` and `_`, keep capitals and brand words, capitalize the other words and join with one space. Brand words stay exact: `ICloud`, `ChatGPT`, `CoreML`, `OpenAI`, `LiteRT`, `RoPE`, `IPhone`, `QoL`.
- The checker reports a missing or wrong header form as `header-missing`.

---

## 3. SECTION DIVIDERS

A file of 200 lines or more takes numbered ALL-CAPS dividers, one line each.

```swift
// MARK: - 1. IMPORTS
```

- The form is `// MARK: - ` then the number, a full stop, a space and the label in capitals.
- A code name keeps its spelling. A brand word is in capitals in a label. A type label is capital words, not the type name.
- Number from 1 in the order the file already has. A divider labels the order the file already has and never imposes a new order.
- The count includes the three header lines, so a 199-line file before its header takes dividers.
- A test source takes the header and comment rules and no dividers, whatever its length.
- No tool writes or checks a divider, so a comment-only pass reviews them by hand.

---

## 4. COMMENT RULES

| Rule | Verdict | Swift form |
|------|---------|------------|
| WHY not WHAT | Applies as written | Delete a comment that repeats the code. Never invent a reason |
| Capital first letter | Applies as written | A plain comment sentence starts with a capital, except an identifier, URL or directive |
| Comment on the line before | Applies as written | Move a trailing comment to its own line above the code |
| No commented-out code | Applies as written | Delete it |
| No ephemeral pointers | Applies as written | Remove issue, PR, task, requirement, packet and `specs/` references and keep the reason |
| Current behavior, not history | Applies as written | Rewrite history words in the present tense |
| Three comments per ten lines | Upper bound only | Never add a comment to reach a count |
| Doc comment form | Left to the surface | Keep `///` comments and do not add them in bulk |

- Only real comments count. A `//` inside a string, raw string, multi-line string or regex literal is not a comment.
- A `// MARK:`, `///` or `//!` line is not a plain line comment and keeps its text and place.
- Capital-first exceptions: a first word with a digit, `_`, `.`, `(`, `:`, `=`, `/` or inner capital, a code name or literal (`nil`, `true`, `false`, `self`, a declared function or type), a URL, a directive such as `swiftlint`, `shellcheck`, `pylint` or `pragma`, or a continuation of the previous plain comment line.
- Placement: put the comment directly above the code at its indentation. Do not move one inside a multi-line string, after a trailing backslash or when it starts with a directive.
- Ephemeral patterns that must go: issue and PR numbers, `T###`, `REQ-###`, `CHK-###`, `specs/` paths, packet numbers and hyphenated packet ids. History words: `used to`, `previously`, `no longer`, `was changed`, `legacy`, `originally`.
- Checker rules: `header-missing`, `spdx-missing`, `comment-lowercase`, `comment-trailing`, `comment-issue-id`. `comment-history` is advice only.
- `spdx-missing` means the file does not carry exactly one `SPDX-License-Identifier` line comment whose identifier its path expects: `Apache-2.0` for first-party sources and `MIT` for `phosphor-icon.swift`, `transcriber-llm` and `whisper-preview-segment-seeker.swift`.

---

## 5. OBJECTIVE-C, C, SHELL AND PYTHON

- `.m`, `.h` and `.c` files take the Swift header, the same name rule and the same comment rules. They take no divider.
- Shell header is three `#` lines below line 1. Line 1 stays untouched. The name is the stem in capitals, such as `BUILD NATIVE APP`. The header is lines 2 to 4.
- Shell strict mode does not apply to existing scripts. Do not add `set -euo pipefail` and do not change the shebang.
- Shell dividers are one `#` line in the numbered ALL-CAPS form.
- Python header applies and sits after a shebang and encoding line when present. The name is the stem in title case. During a comment-only conversion, do not add or edit a module docstring because it changes `__doc__`. Ordinary script authoring follows the shared Python docstring rules.
- The checker enforces only a non-empty name after the prefix, so the exceptions below are convention, not checked rule.
- A shell test script may move TEST to the end of the name or shorten the stem: `APP INSTALL TEST` for `test_app_install.sh`, `UPDATE FEED PUBLICATION TEST` for `test_update_feed_publication.sh` and `DEV SEED TEST` for `test_dev_seed_from_prod.sh`.
- A shell wrapper may carry a descriptive name: `APP WRAPPER` for `app.sh` and `TRANSCRIBER SPM CACHE` for `spm_cache.sh`.
- A Python test under `scripts/checks/` uses the `<Name> Tests` form, such as `Convention Check Tests` for `test_convention_check.py`, while the `app/scripts/` test files keep Test first.
- A Python script may carry a descriptive name: `Check Screenshot Set` for `check_set.py`.
- A Python line comment that is not the header takes the comment rules. A trailing comment in Python is never reported as `comment-trailing`. A trailing comment in Swift, Objective-C or C is reported as `comment-trailing` unless it starts with a directive. In shell files the checker returns after the header and SPDX checks, so no shell comment rule is reported.
- A comment-only conversion pass is a review rule, not a checker rule today: it must leave the Python `ast.dump` equal and insert only blank or `#` lines in shell. No command in this repository runs that comparison.

---

## 6. KEBAB-CASE FILE AND FOLDER NAMES

Every Swift file is renamed to kebab-case. The `.swift` ending stays.

1. `main.swift` and `Package.swift` keep their names.
2. `+` splits the stem into parts. Each part is converted alone and the `+` stays.
3. `_` becomes `-`.
4. A run of capitals is one word. A following lowercase letter starts the next word with the last capital. `TranscriberCLITests` becomes `transcriber-cli-tests`.
5. A capital after a lowercase letter or digit starts a new word. A digit never starts a word.
6. Lowercase everything.
7. Eight brand words stay whole before splitting: `ICloud` to `icloud`, `ChatGPT` to `chatgpt`, `CoreML` to `coreml`, `OpenAI` to `openai`, `LiteRT` to `litert`, `RoPE` to `rope`, `IPhone` to `iphone`, `QoL` to `qol`.

- Type names and identifiers do not change. A renamed identifier is an API change.
- A new name must not collide with another file in the folder, another base name in the target or any tracked file.
- A build file, script or test string that holds an old base name is rewritten as a whole word.
- A case-only rename takes two steps on a case-insensitive disk.
- A folder under an app package whose name holds a capital takes the same kebab rule. `TranscriberNative` becomes `transcriber-native`. Swift module, target, product and package names do not change. A SwiftPM target names its folder with `path:` in `Package.swift`.

---

## 7. WHAT NEVER CHANGES

- No code token changes. No declaration moves, because a move can change memberwise initializers, `CaseIterable` order and layout.
- No identifier is renamed and no `UPPER_SNAKE` constant is introduced.
- A string literal keeps its exact bytes, including multi-line, raw and interpolated strings and regex literals.
- Doc comments, `//!` comments, block comments, license lines and provenance lines are kept byte-identical.
- Excluded paths in `scripts/checks/exclusions.txt` never change.
- No formatter runs, no line is wrapped for length and no file is split for length.

---

## 8. SHARED SWIFT SURFACE

The generic Swift surface from `075-sk-code-alignment` Track A is the authority for style, quality standards, SwiftUI state, concurrency and the generic Swift checklist. When 075 Track A is landed in the Skilled checkout it lives under `.skilled/skills/sk-code/sk-code-skilled/references/swift/` and `.skilled/skills/sk-code/sk-code-skilled/assets/checklists/swift-checklist.md`. Today Track A is not landed there, as the 075 spec's Handoff Criteria and Scope Boundary record. When Track A is not present, keep only the local rules above and record the gap.
