# Contributing to Skilled Transcriber

Thank you for wanting to improve Skilled Transcriber. This guide covers the contributor contract and the rules a pull request has to pass.

---

## 1. OVERVIEW

Fork the repository and clone it. The local development build, test commands, telemetry, release signing and SwiftPM cache rules live in the sk-code surface at [`../sk-code--skilled-transcriber/SKILL.md`](../sk-code--skilled-transcriber/SKILL.md). Follow [Code style](#2-code-style), sign every non-merge commit as [Commit messages](#3-commit-messages) describes, and open a pull request with the details [Pull requests](#4-pull-requests) asks for. [What to contribute](#5-what-to-contribute) lists the changes the project wants most, and [Questions and security](#6-questions-and-security) covers help and private reports.

Local checks and CI verify the change. Every non-merge commit also needs a valid Developer Certificate of Origin sign-off and a pull request must disclose material AI assistance.

---

## 2. CODE STYLE

Follow the app's source conventions in [`../sk-code--skilled-transcriber/references/swift/skilled-transcriber-swift.md`](../sk-code--skilled-transcriber/references/swift/skilled-transcriber-swift.md) and the rules in [`AGENTS.md`](AGENTS.md). The old conventions file at [`../sk-cli--skilled-transcriber/references/code-conventions.md`](../sk-cli--skilled-transcriber/references/code-conventions.md) is a pointer to the local mode. Match the Swift and SwiftPM style of the surrounding files, keep changes focused and name new Swift files in kebab-case.

Keep the visible product naming as `Skilled Transcriber` with the short label `Transcriber`. Never rename bundle identifiers, executable names, Application Support directories, database paths or keychain identities as part of copy cleanup.

Never commit meeting content, personal names, email addresses, transcripts, API keys or other secrets. Do not commit generated build artifacts, app bundles, model files or local application data.

---

## 3. COMMIT MESSAGES

### Developer Certificate of Origin

Every non-merge commit contributed to Skilled Transcriber must be signed off under the [Developer Certificate of Origin 1.1](DCO). The sign-off certifies that you created the contribution or otherwise have the right to submit it under the repository's open-source license.

Add the sign-off automatically when creating a commit:

```bash
git commit --signoff -m "Describe the change"
```

The resulting commit message must contain a trailer using your real name and an email address associated with the commit:

```text
Signed-off-by: Your Name <your-email@example.com>
```

A DCO sign-off is different from a cryptographic Git commit signature. Every non-merge commit in a pull request must contain a valid `Signed-off-by` trailer. The contributor who authored a commit must provide its sign-off. Maintainers will not sign on another contributor's behalf or override a missing sign-off.

This requirement applies to every pull request merged after adoption of this policy, including pull requests that were already open when the policy was adopted. If an existing pull request contains unsigned commits, amend or rebase those commits with `--signoff`, or follow the individual remediation instructions reported by the maintainers.

---

## 4. PULL REQUESTS

### Description

Keep changes focused and include tests for behavioral changes. Mention the test commands you ran in the pull request description.

- Use `TRANSCRIBER_SKIP_SIGN=1` for local app verification unless you have a valid signing identity.
- Keep the app local-only. A signed build with an iCloud entitlement is refused.
- Avoid committing generated build artifacts, app bundles, model files or local application data.
- Identify third-party code, models, datasets, media or other assets in the pull request description. Include the source and applicable license or terms.

If you used an AI coding tool or agent, you remain responsible for every contribution you submit. In the pull request description:

- disclose material AI assistance and name the tool or service
- confirm that you reviewed and tested the resulting changes
- identify any third-party code, data, model output or license obligations
- do not submit secrets, confidential information or material you lack the right to contribute

### Checks

CI runs the conversion checker tests, the convention check and the README screenshot check, which verifies that the README screenshots match the screenshot library. The Swift test shards run only on a local Mac through the hand-written filtered swift test command in [maintenance/README.md](maintenance/README.md#3-wrapper-commands). bash scripts/app.sh build builds and verifies the app but does not run run_tests.

### What Reviewers Look For

Reviewers look for a focused change with tests for changed behavior, the test commands listed in the description, a valid DCO sign-off and the AI-assistance disclosure. Third-party material must carry its source and license or terms. No change may add a network analytics vendor or event sender without an operator decision.

---

## 5. WHAT TO CONTRIBUTE

The project wants focused bug fixes, features covered by tests and corrections to documentation that match the current behavior. Start from the existing tests under `app/native/tests/` and add coverage for each behavior change. Keep the change small enough to review, report the verification you ran and leave unrelated cleanup out.

Before contributing, confirm that you have the right to submit the work. If the contribution was created in the course of employment, contracting, research or another relationship that may affect ownership, obtain any permission required by that relationship before submitting it.

---

## 6. QUESTIONS AND SECURITY

Open an issue or a pull request for a question or a proposal. Report a security problem privately through the repository Security tab, never in a public issue. Never paste meeting content, API keys or private data into an issue or a pull request.

---

## 7. LICENSE

Skilled Transcriber is licensed under the [Apache License 2.0](../LICENSE). By submitting a contribution, you agree that your contribution is licensed under the same Apache License 2.0. Your DCO sign-off certifies that you have the right to submit the contribution under those terms.

Do not submit material that you do not have the right to contribute. If the contribution was created in the course of employment, contracting, research or another relationship that may affect ownership, obtain any permission required by that relationship before submitting it.

Identify third-party code, models, datasets, media or other assets in the pull request description. Include the source and applicable license or terms.
