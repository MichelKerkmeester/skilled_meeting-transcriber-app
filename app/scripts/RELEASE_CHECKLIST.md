---
title: "Skilled Transcriber Release Checklist"
description: "Manual verification checklist for the app release scripts, signing profiles, notarization, appcast metadata and Homebrew cask."
trigger_phrases:
  - "release checklist"
  - "release verification"
  - "notarize and staple"
  - "homebrew cask release"
version: 1.0.0.0
---

# Skilled Transcriber Release Checklist

---

## 1. OVERVIEW

Run `./scripts/release.sh [version]`: it automates steps 1-9 and is the only official release path.

Source of truth:
- GitHub Releases hosts the official DMG binaries
- The GitHub release carries `appcast.xml`, the update feed the app reads. The preproduction app reads its own feed from the fixed release `preprod-feed`, because the `latest` address skips prereleases
- The official `Homebrew/homebrew-cask` cask tracks the verified GitHub Release DMG
- Marketing surfaces may link to those assets, but they are not release authorities

This checklist is for **verification** after the script runs, and for manual recovery if any step fails.

**Fork note:** Skilled Transcriber builds and installs with `bash scripts/app.sh build` and `bash scripts/app.sh install`. The upstream Sparkle release pipeline this checklist verifies has never run for this fork. `release.sh` starts a new `docs/appcast.xml` at the first release and touches no site files, which are not in this tree. Read the appcast and docs steps below as reference until a release has gone through.

---

## 2. PRE-RELEASE

- [ ] All changes merged to `main`
- [ ] `swift test --package-path native` - all tests pass
- [ ] Version bumped in `scripts/build_native_app.sh` (CFBundleVersion + CFBundleShortVersionString)
- [ ] No uncommitted changes (`git status` clean)
- [ ] Homebrew installed and updated enough to run post-release `brew livecheck --cask skilled-transcriber`

---

## 3. SIGNING PROFILES

The app is local-only. No build may carry an iCloud container, a CloudKit service or an iCloud environment, and `scripts/verify_local_only_entitlements.sh` refuses one that does. A provisioning profile is optional. When one is used, its app identifier must match the bundle ID and its certificate must match the signing identity.

- [ ] Dev lanes `TranscriberDev` / `com.skilled.transcriber.dev` and `com.skilled.transcriber.dev.a/b/c`
  - Sign with `LocalOnly.entitlements` and need no profile
  - Use an Apple Development identity on team `PYJLSWYJ2N`, which the build resolves or reads from `TRANSCRIBER_SIGN_IDENTITY`

- [ ] Preprod `TranscriberPreprod` / `com.skilled.transcriber.preprod`
  - Use the Developer ID release identity unless intentionally overriding `TRANSCRIBER_SIGN_IDENTITY`

- [ ] Stable `Skilled Transcriber` / `com.skilled.transcriber`
  - Use a `Developer ID Application` identity on team `PYJLSWYJ2N`
  - Final app and DMG must be notarized, stapled, and accepted by Gatekeeper

If launch fails with `No matching profile found`, the embedded profile, bundle ID, entitlements, or signing identity do not match.

---

## 4. BUILD AND SIGN

- [ ] `scripts/build_native_app.sh` completes without error
- [ ] App installed to `"/Applications/Skilled Transcriber.app"`
- [ ] Verify signature: `codesign -dvvv "/Applications/Skilled Transcriber.app" 2>&1 | grep "Authority"`
  - Must show a `Developer ID Application` identity on team `PYJLSWYJ2N`
- [ ] Verify the built app, the app in the local DMG and the app in the downloaded GitHub release DMG:
  ```bash
  scripts/verify_local_only_entitlements.sh "/Applications/Skilled Transcriber.app"
  scripts/verify_local_only_entitlements.sh "/Volumes/Skilled Transcriber/Skilled Transcriber.app"
  ```
  - Must print `Entitlements are local-only`
- [ ] The stable release creates a dedicated `codex/release-<version>-appcast` PR for the upstream Sparkle appcast and site metadata files (not present in this fork tree). It must not push those files directly to `main`.
- [ ] Merge the release metadata PR only after confirming its Sparkle enclosure URL, length, EdDSA signature, version, and release notes match the verified GitHub Release asset.

---

## 5. NOTARIZE AND STAPLE

**The app bundle must be stapled BEFORE the DMG is created. Failure to do this causes "damaged app" errors.**

- [ ] **Step 1: Notarize the app bundle**
  ```bash
  ditto -c -k --keepParent "/Applications/Skilled Transcriber.app" SkilledTranscriber-app.zip
  xcrun notarytool submit SkilledTranscriber-app.zip --keychain-profile "$TRANSCRIBER_NOTARY_PROFILE" --wait
  ```
  - Must show `status: Accepted`

- [ ] **Step 2: Staple the app bundle**
  ```bash
  xcrun stapler staple "/Applications/Skilled Transcriber.app"
  ```
  - Must show `The staple and validate action worked!`

- [ ] **Step 3: Create DMG from the STAPLED app**
  ```bash
  ./scripts/create_dmg.sh "/Applications/Skilled Transcriber.app" dist-release
  ```

- [ ] **Step 4: Notarize the DMG**
  ```bash
  xcrun notarytool submit dist-release/SkilledTranscriber-X.Y.Z.dmg --keychain-profile "$TRANSCRIBER_NOTARY_PROFILE" --wait
  ```
  - Must show `status: Accepted`

- [ ] **Step 5: Staple the DMG**
  ```bash
  xcrun stapler staple dist-release/SkilledTranscriber-X.Y.Z.dmg
  ```

---

## 6. VERIFY

- [ ] **Mount the DMG and test the app inside it:**
  ```bash
  hdiutil attach dist-release/SkilledTranscriber-X.Y.Z.dmg
  spctl -a -vv "/Volumes/Skilled Transcriber/Skilled Transcriber.app"
  ```
  - Must show `accepted` and `source=Notarized Developer ID`
  - If it shows `rejected`, the app was not stapled before DMG creation. Go back to section 5 step 2.

- [ ] **Verify DMG has hardened runtime:**
  ```bash
  codesign -dvvv dist-release/SkilledTranscriber-X.Y.Z.dmg 2>&1 | grep "flags"
  ```
  - Must show `flags=0x10000(runtime)`, otherwise `create_dmg.sh` is broken

- [ ] **Install and launch:**
  ```bash
  cp -R "/Volumes/Skilled Transcriber/Skilled Transcriber.app" "/Applications/Skilled Transcriber.app"
  open "/Applications/Skilled Transcriber.app"
  ```
  - No Gatekeeper warnings
  - App launches normally
  - Existing data (dictations, meetings) is intact

- [ ] **Verify version:**
  ```bash
  defaults read "/Applications/Skilled Transcriber.app"/Contents/Info.plist CFBundleShortVersionString
  ```

---

## 7. RELEASE STAGING

- [ ] **Create a draft GitHub Release and upload the DMG**
- [ ] **Re-download the hosted draft DMG and verify it matches the local artifact**
  ```bash
  gh release download vX.Y.Z -p "SkilledTranscriber-X.Y.Z.dmg" -D /tmp/transcriber-release-verify --clobber
  shasum -a 256 dist-release/SkilledTranscriber-X.Y.Z.dmg /tmp/transcriber-release-verify/SkilledTranscriber-X.Y.Z.dmg
  spctl -a -vv -t open --context context:primary-signature /tmp/transcriber-release-verify/SkilledTranscriber-X.Y.Z.dmg
  xcrun stapler validate /tmp/transcriber-release-verify/SkilledTranscriber-X.Y.Z.dmg
  ```
  - The local and hosted SHA256 hashes must match exactly
  - Must show `accepted` and `The validate action worked!`

---

## 8. APPCAST AND DOCS

The upstream Sparkle metadata files used below are not part of this fork tree. Point these variables at the upstream metadata when verifying the upstream flow:

```bash
APPCAST_FILE="path/to/upstream/appcast.xml"
RELEASE_NOTES_FILE="path/to/upstream/release-notes/X.Y.Z.md"
SITE_INDEX="path/to/upstream/site/index.html"
SITE_LLMS="path/to/upstream/site/llms.txt"
```

- [ ] **Generate the new release item without replacing appcast history:**
  ```bash
  generated_appcast="$(mktemp)"
  native/.build/artifacts/sparkle/Sparkle/bin/generate_appcast \
    dist-release/ -o "$generated_appcast"
  python3 scripts/update_appcast_release_notes.py \
    "$generated_appcast" \
    --sparkle-version X.Y.Z \
    --short-version X.Y.Z \
    < "$RELEASE_NOTES_FILE"
  python3 scripts/merge_appcast_item.py \
    --existing "$APPCAST_FILE" \
    --generated "$generated_appcast" \
    --version X.Y.Z \
    --output "$APPCAST_FILE"
  rm "$generated_appcast"
  ```

- [ ] **Confirm historical items are unchanged.** `merge_appcast_item.py` rejects duplicate versions and noncanonical historical URLs, normalizes the new item to GitHub Releases, and removes unhosted delta enclosures.

- [ ] **Update download link** in the upstream site page (`$SITE_INDEX`, both the `<a>` href and JSON-LD `downloadUrl`)

- [ ] **Verify Sparkle update flow metadata and artifact:**
  ```bash
  scripts/verify_update_flow.sh --version X.Y.Z --dmg dist-release/SkilledTranscriber-X.Y.Z.dmg --require-notarized
  ```

- [ ] **Push the appcast + download-link metadata branch:**
  ```bash
  git switch -c codex/release-X.Y.Z-appcast
  git add "$APPCAST_FILE" "$SITE_INDEX"
  git add "$SITE_LLMS"
  git commit -m "Update appcast for vX.Y.Z"
  git push -u origin codex/release-X.Y.Z-appcast
  ```

- [ ] **Open the release-metadata PR while the GitHub Release remains a draft.**

  If the final GitHub publication call fails after this point, rerun the same
  `release.sh X.Y.Z` command from exact `origin/main`. The pipeline recognizes
  the existing versioned metadata branch and open PR, revalidates the hosted
  notarized artifact, Production CloudKit entitlements, and appcast, then safely
  resumes publication without recreating release metadata.
  - If appcast generation, release-note injection, validation, commit, push, or PR creation fails, stop and leave the GitHub Release as a draft.

- [ ] **Publish the verified draft release only after the metadata PR exists.**

---

## 9. HOMEBREW CASK

- [ ] **Verify the official Homebrew cask autobump path**
  - The canonical release flow runs `brew livecheck --cask skilled-transcriber` after the GitHub Release is published
  - It also runs `brew bump --cask --no-pull-requests skilled-transcriber` to confirm BrewTestBot owns update PRs
  - Homebrew's BrewTestBot owns official cask bump PRs for `skilled-transcriber` and opens them automatically about every 3 hours
  - If a PR does not appear after the next autobump cycle, investigate livecheck/autobump rather than using `brew bump-cask-pr`
  - Set `TRANSCRIBER_SKIP_HOMEBREW_CHECK=1` only when intentionally skipping the release-time livecheck

- [ ] **Verify the official cask install path if the cask changed shape**
  ```bash
  brew install --cask skilled-transcriber
  ```

- [ ] **Verify the Homebrew CLI alias when the cask exposes the bundled binary**
  ```bash
  brew install skilled-transcriber
  command -v transcriber-cli
  transcriber-cli transcribe --help
  ```

---

## 10. POST-RELEASE

- [ ] Verify the release serves the appcast: `curl -sL https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app/releases/latest/download/appcast.xml | head -5`
- [ ] Verify the GitHub Release page exposes the DMG you just uploaded
- [ ] Verify the upstream site page and its `llms.txt` metadata point to the newly published GitHub Release DMG
- [ ] Optional: install previous version and confirm Sparkle shows update prompt
