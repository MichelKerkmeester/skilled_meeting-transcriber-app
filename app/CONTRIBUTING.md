# Contributing to Skilled Transcriber

Thank you for wanting to improve Skilled Transcriber. This guide covers the setup and the rules a pull request has to pass.

---

## 1. OVERVIEW

Fork the repository and clone it, then follow [Development setup](#2-development-setup) to build the isolated dev app and run the tests. Keep the change focused and follow [Code style](#3-code-style). Sign every non-merge commit as [Commit messages](#4-commit-messages) describes, and open a pull request with the details [Pull requests](#5-pull-requests) asks for. [What to contribute](#6-what-to-contribute) lists the changes the project wants most, and [Questions and security](#7-questions-and-security) covers help and private reports.

Local checks and CI verify the change. Every non-merge commit also needs a valid Developer Certificate of Origin sign-off and a pull request must disclose material AI assistance.

---

## 2. DEVELOPMENT SETUP

### Prerequisites

- macOS 26 build host (the app deployment target remains macOS 14.2)
- Xcode 26.6 (Swift 6.3), matching CI. MLX Swift requires Swift 6.3
- Apple Silicon Mac for the main app workflows

### Local Development Build

Maintainer release builds are signed with a Developer ID certificate that external contributors do not have. For local development, build the isolated dev app without signing:

```bash
MUESLI_SKIP_SIGN=1 ./scripts/dev-test.sh
```

Meeting echo cancellation (LocalVQE) defaults to LocalVQE. The GGUF model is committed under `muesli-native/local-vqe/models/`, but the shared libraries under `muesli-native/local-vqe/lib/` are gitignored. Build them once before packaging if you need the default AEC path (otherwise the app falls back to DTLN):

```bash
./scripts/build_localvqe.sh
MUESLI_SKIP_SIGN=1 ./scripts/dev-test.sh
```

`scripts/build_native_app.sh` refuses signed packaging without a complete LocalVQE runtime (`liblocalvqe` plus its `libggml*` companions, especially `libggml-base`, including transitive `otool` deps). That includes maintainer `./scripts/dev-test.sh` runs that do not set `MUESLI_SKIP_SIGN=1`: the gate is keyed on signing, not debug/release. Unsigned packaging (`MUESLI_SKIP_SIGN=1`) prints a loud warning and continues. Override with `MUESLI_REQUIRE_LOCALVQE=1` (fail) or `MUESLI_ALLOW_MISSING_LOCALVQE=1` (unsigned only). To build the runtime inline during packaging, set `MUESLI_BUILD_LOCALVQE=1`.

To force a specific runtime AEC processor while testing:

```bash
MUESLI_AEC_PROCESSOR=dtln MUESLI_SKIP_SIGN=1 ./scripts/dev-test.sh
MUESLI_AEC_PROCESSOR=localvqe-strict MUESLI_SKIP_SIGN=1 ./scripts/dev-test.sh
```

`localvqe-strict` does not fall back to DTLN when LocalVQE fails to load.

That installs `/Applications/MuesliDev.app` with bundle ID `com.muesli.dev` and stores data under `~/Library/Application Support/MuesliDev/`, so it does not touch your production Skilled Transcriber install or data.

By default, `scripts/dev-test.sh` uses local-only entitlements. Maintainer machines keep CloudKit profiles outside this repository under a sibling `muesli-ios/secrets/` directory, but those profiles are used only when `--cloud-entitlements` is passed. External contributors should not need Apple Developer account access for ordinary local development.

Useful dev commands:

```bash
MUESLI_SKIP_SIGN=1 ./scripts/dev-test.sh                # Build and launch MuesliDev
MUESLI_SKIP_SIGN=1 ./scripts/dev-test.sh --reset        # Re-run onboarding, keep data
MUESLI_SKIP_SIGN=1 ./scripts/dev-test.sh --local-only   # Force local-only entitlements
./scripts/dev-reset-permissions.sh                      # Reset macOS privacy permissions for MuesliDev
```

If you do have your own signing certificate, you can override the identity:

```bash
MUESLI_SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" ./scripts/dev-test.sh
```

Cotypist is bundled by default but stays off until enabled in Settings. It needs a signing identity with a team ID, either Developer ID or Apple Development. Its input method only sends what you type to the Skilled Transcriber app signed by its own team. In an ad-hoc build (`MUESLI_SKIP_SIGN=1`) it has no team to check against, so it sends nothing and shows no suggestions. Nothing reports this failure.

Cloud-entitled local builds require a provisioning profile whose App ID matches the selected bundle ID and whose certificate matches the signing identity:

```bash
MUESLI_PROVISIONING_PROFILE="/path/to/profile.provisionprofile" \
MUESLI_SIGN_IDENTITY="Apple Development: Your Name (TEAMID)" \
MUESLI_CODESIGN_TIMESTAMP=none \
  ./scripts/dev-test.sh --cloud-entitlements
```

If `--cloud-entitlements` is passed explicitly and no matching profile is available, the script fails before building. That is expected. Use `--local-only` for contributor builds that do not exercise iCloud sync. Maintainers switching an existing dev app from Developer ID/local-only signing to Apple Development/CloudKit signing may need to regrant macOS privacy permissions once because macOS tracks permissions against the app's signing requirement.

### Telemetry In Development

The fork sends no network telemetry. `MuesliTelemetry` is local-only, and the local word counts in Insights are read from the on-device database. Build scripts carry no analytics identifiers or channel settings.

Do not add a network analytics vendor or event sender to this fork without an operator decision. Local diagnostics stay on the Mac and never include audio, transcripts, meeting or calendar titles, clipboard or screen contents, API keys, auth tokens, local file paths, raw logs, database content, raw localized error messages, or other user-provided text.

### Release Signing

Official preprod and stable release scripts require maintainer-only Developer ID provisioning profiles:

- `com.muesli.preprod` for `scripts/release-preprod.sh`
- `com.muesli.app` for `scripts/release.sh`

Those profiles are not committed to the repository. Maintainers pass them with `MUESLI_PROVISIONING_PROFILE`. Contributors should not need to run these release scripts for normal PR validation.

Before packaging a signed release, ensure a complete LocalVQE runtime is present (`./scripts/build_localvqe.sh`). `build_native_app.sh` fails closed when those dylibs are missing or incomplete. `MUESLI_ALLOW_MISSING_LOCALVQE=1` is an unsigned-development override only and cannot bypass signed release packaging.

### SwiftPM Build Cache

SwiftPM writes build artifacts to `muesli-native/.build` by default, which can become large across worktrees. Use a shared scratch path for local testing:

```bash
MUESLI_SWIFTPM_SCRATCH_PATH="$HOME/Library/Caches/muesli-spm/dev" \
  MUESLI_SKIP_SIGN=1 ./scripts/dev-test.sh
```

Do not run concurrent builds from different worktrees into the same scratch path. Use separate names such as `dev`, `test`, or `agent-1`.

### Testing Changes

Run the native test package:

```bash
swift test --package-path muesli-native
```

For CI-sized local checks, use the shard script:

```bash
./scripts/run_ci_test_shard.sh core
./scripts/run_ci_test_shard.sh dictation-transcription
./scripts/run_ci_test_shard.sh meetings
```

For direct SwiftPM test runs with a shared cache:

```bash
swift test --package-path muesli-native \
  --scratch-path "$HOME/Library/Caches/muesli-spm/test"
```

The full app gate builds and verifies the staged app and runs the test filter list. Run it from the repository root on a Mac:

```bash
bash scripts/fork.sh build
```

Documentation-only changes do not require an app rebuild.

---

## 3. CODE STYLE

Follow the app's source conventions in [references/code-conventions.md](../references/code-conventions.md) and the rules in [app/AGENTS.md](AGENTS.md). Match the Swift and SwiftPM style of the surrounding files, keep changes focused and name new Swift files in kebab-case.

Keep the visible product naming as `Skilled Transcriber` with the short label `Transcriber`. Never rename bundle identifiers, executable names, Application Support directories, database paths or keychain identities as part of copy cleanup.

Never commit meeting content, personal names, email addresses, transcripts, API keys or other secrets. Do not commit generated build artifacts, app bundles, model files or local application data.

---

## 4. COMMIT MESSAGES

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

This requirement applies to every pull request merged after adoption of this policy, including pull requests that were already open when the policy was adopted. If an existing pull request contains unsigned commits, amend or rebase those commits with `--signoff`, or follow the individual remediation instructions reported by the DCO check.

---

## 5. PULL REQUESTS

### Description

Keep changes focused and include tests for behavioral changes. Mention the test commands you ran in the pull request description.

- Use `MUESLI_SKIP_SIGN=1` for local app verification unless you have a valid signing identity.
- Use `--local-only` unless your change specifically needs iCloud/CloudKit entitlements.
- Avoid committing generated build artifacts, app bundles, model files or local application data.
- Identify third-party code, models, datasets, media or other assets in the pull request description. Include the source and applicable license or terms.

If you used an AI coding tool or agent, you remain responsible for every contribution you submit. In the pull request description:

- disclose material AI assistance and name the tool or service
- confirm that you reviewed and tested the resulting changes
- identify any third-party code, data, model output or license obligations
- do not submit secrets, confidential information or material you lack the right to contribute

### Checks

CI runs the test shards and the conversion checker tests. The documentation check verifies that README screenshots match the screenshot library. A DCO check verifies the `Signed-off-by` trailer on every non-merge commit. The local app gate runs on a Mac through `bash scripts/fork.sh build` from the repository root.

### What Reviewers Look For

Reviewers look for a focused change with tests for changed behavior, the test commands listed in the description, a valid DCO sign-off and the AI-assistance disclosure. Third-party material must carry its source and license or terms. No change may add a network analytics vendor or event sender without an operator decision.

---

## 6. WHAT TO CONTRIBUTE

The project wants focused bug fixes, features covered by tests and corrections to documentation that match the current behavior. Start from the existing tests under `muesli-native/tests/` and add coverage for each behavior change. Keep the change small enough to review, report the verification you ran and leave unrelated cleanup out.

Before contributing, confirm that you have the right to submit the work. If the contribution was created in the course of employment, contracting, research or another relationship that may affect ownership, obtain any permission required by that relationship before submitting it.

---

## 7. QUESTIONS AND SECURITY

Open an issue or a pull request for a question or a proposal. Report a security problem privately through the repository Security tab, never in a public issue. Never paste meeting content, API keys or private data into an issue or a pull request.

---

## 8. LICENSE

Skilled Transcriber is licensed under the [Apache License 2.0](../LICENSE). By submitting a contribution, you agree that your contribution is licensed under the same Apache License 2.0. Your DCO sign-off certifies that you have the right to submit the contribution under those terms.

Do not submit material that you do not have the right to contribute. If the contribution was created in the course of employment, contracting, research or another relationship that may affect ownership, obtain any permission required by that relationship before submitting it.

Identify third-party code, models, datasets, media or other assets in the pull request description. Include the source and applicable license or terms.
