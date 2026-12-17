---
title: "Muesli Release Checklist"
description: "Manual verification checklist for the app release scripts, signing profiles, notarization, appcast metadata and Homebrew cask."
trigger_phrases:
  - "release checklist"
  - "release verification"
  - "notarize and staple"
  - "homebrew cask release"
version: 1.0.0.0
---

# Muesli Release Checklist

---

## 1. OVERVIEW

Run `./scripts/release.sh [version]`: it automates steps 1-9 and is the only official release path.

Source of truth:
- GitHub Releases hosts the official DMG binaries
- GitHub Pages hosts the Sparkle appcast consumed by the app
- The official `Homebrew/homebrew-cask` cask tracks the verified GitHub Release DMG
- Marketing surfaces may link to those assets, but they are not release authorities

This checklist is for **verification** after the script runs, and for manual recovery if any step fails.

**Fork note:** Skilled Transcriber builds and installs with `bash scripts/fork.sh build` and `bash scripts/fork.sh install`. The upstream Sparkle release pipeline this checklist verifies expects upstream appcast, site and release-note files that are not in this fork tree, so the appcast and docs steps below are upstream reference only.

---

## 2. PRE-RELEASE

- [ ] All changes merged to `main`
- [ ] `swift test --package-path muesli-native` - all tests pass
- [ ] Version bumped in `scripts/build_native_app.sh` (CFBundleVersion + CFBundleShortVersionString)
- [ ] No uncommitted changes (`git status` clean)
- [ ] Homebrew installed and updated enough to run post-release `brew livecheck --cask muesli`

---

## 3. SIGNING PROFILES

Muesli's default entitlements include CloudKit (`iCloud.com.mueslihq.muesli`). Any cloud-entitled build must be signed with a provisioning profile whose app identifier matches the bundle ID and whose certificate matches the signing identity.

- [ ] Dev lane `MuesliDev` / `com.muesli.dev`
  - Use profile: `../muesli-ios/secrets/mueslimacosdevcloudkitcommueslidev.provisionprofile`
  - Use identity: `Apple Development: Pranav Hari Guruvayurappan (59WTZW55XG)`
  - Use `MUESLI_CODESIGN_TIMESTAMP=none`
  - `scripts/dev-test.sh --cloud-entitlements` auto-selects these values when that local profile exists

- [ ] Named dev lanes `com.muesli.dev.a/b/c`
  - Default to local-only entitlements and do not need a CloudKit profile
  - If running with `--cloud-entitlements`, provide a lane-specific profile and matching Apple Development identity

- [ ] Preprod `MuesliPreprod` / `com.muesli.preprod`
  - Export `MUESLI_PROVISIONING_PROFILE=/path/to/com.muesli.preprod.profile`
  - Maintainer local profile: `../muesli-ios/secrets/mueslimacospreproddeveloperidcloudkit.provisionprofile`
  - Use the Developer ID release identity unless intentionally overriding `MUESLI_SIGN_IDENTITY`
  - Verify the embedded profile carries `iCloud.com.mueslihq.muesli`

- [ ] Stable `Muesli` / `com.muesli.app`
  - Export `MUESLI_PROVISIONING_PROFILE=/path/to/com.muesli.app.profile`
  - Maintainer local profile: `../muesli-ios/secrets/mueslimacosproductiondeveloperidcloudkit.provisionprofile`
  - Use `Developer ID Application: Pranav Hari Guruvayurappan (58W55QJ567)`
  - Final app and DMG must be notarized, stapled, and accepted by Gatekeeper

If launch fails with `No matching profile found`, the embedded profile, bundle ID, entitlements, or signing identity do not match.

---

## 4. BUILD AND SIGN

- [ ] `scripts/build_native_app.sh` completes without error
- [ ] App installed to `/Applications/Skilled Transcriber.app`
- [ ] Verify signature: `codesign -dvvv /Applications/Skilled Transcriber.app 2>&1 | grep "Authority"`
  - Must show `Developer ID Application: Pranav Hari Guruvayurappan (58W55QJ567)`
- [ ] Verify effective entitlements:
  ```bash
  codesign -d --entitlements :- /Applications/Skilled Transcriber.app | plutil -p -
  ```
  - Must show CloudKit container `iCloud.com.mueslihq.muesli`
  - Must show CloudKit environment `Production`
  - Must show APNs environment `production` when using the production Developer ID CloudKit profile
- [ ] Verify the built app:
  ```bash
  scripts/verify_signed_cloud_entitlements.sh /Applications/Skilled Transcriber.app Production com.muesli.app iCloud.com.mueslihq.muesli production
  ```
- [ ] Mount the local DMG, then verify its app:
  ```bash
  scripts/verify_signed_cloud_entitlements.sh /Volumes/Skilled Transcriber/Skilled Transcriber.app Production com.muesli.app iCloud.com.mueslihq.muesli production
  ```
- [ ] Re-download and mount the GitHub release DMG, then verify its app with the same command:
  ```bash
  scripts/verify_signed_cloud_entitlements.sh /Volumes/Skilled Transcriber/Skilled Transcriber.app Production com.muesli.app iCloud.com.mueslihq.muesli production
  ```
- [ ] Stable and pre-production builds explicitly set `MUESLI_ICLOUD_CONTAINER_ENVIRONMENT=Production`. Omission must fail closed.
- [ ] The stable release creates a dedicated `codex/release-<version>-appcast` PR for the upstream Sparkle appcast and site metadata files (not present in this fork tree). It must not push those files directly to `main`.
- [ ] Merge the release metadata PR only after confirming its Sparkle enclosure URL, length, EdDSA signature, version, and release notes match the verified GitHub Release asset.

---

## 5. NOTARIZE AND STAPLE

**The app bundle must be stapled BEFORE the DMG is created. Failure to do this causes "damaged app" errors.**

- [ ] **Step 1: Notarize the app bundle**
  ```bash
  ditto -c -k --keepParent /Applications/Skilled Transcriber.app Muesli-app.zip
  xcrun notarytool submit Muesli-app.zip --keychain-profile MuesliNotary --wait
  ```
  - Must show `status: Accepted`

- [ ] **Step 2: Staple the app bundle**
  ```bash
  xcrun stapler staple /Applications/Skilled Transcriber.app
  ```
  - Must show `The staple and validate action worked!`

- [ ] **Step 3: Create DMG from the STAPLED app**
  ```bash
  ./scripts/create_dmg.sh /Applications/Skilled Transcriber.app dist-release
  ```

- [ ] **Step 4: Notarize the DMG**
  ```bash
  xcrun notarytool submit dist-release/Muesli-X.Y.Z.dmg --keychain-profile MuesliNotary --wait
  ```
  - Must show `status: Accepted`

- [ ] **Step 5: Staple the DMG**
  ```bash
  xcrun stapler staple dist-release/Muesli-X.Y.Z.dmg
  ```

---

## 6. VERIFY

- [ ] **Mount the DMG and test the app inside it:**
  ```bash
  hdiutil attach dist-release/Muesli-X.Y.Z.dmg
  spctl -a -vv "/Volumes/Skilled Transcriber/Skilled Transcriber.app"
  ```
  - Must show `accepted` and `source=Notarized Developer ID`
  - If it shows `rejected`, the app was not stapled before DMG creation. Go back to section 5 step 2.

- [ ] **Verify DMG has hardened runtime:**
  ```bash
  codesign -dvvv dist-release/Muesli-X.Y.Z.dmg 2>&1 | grep "flags"
  ```
  - Must show `flags=0x10000(runtime)`, otherwise `create_dmg.sh` is broken

- [ ] **Install and launch:**
  ```bash
  cp -R "/Volumes/Skilled Transcriber/Skilled Transcriber.app" /Applications/Skilled Transcriber.app
  open /Applications/Skilled Transcriber.app
  ```
  - No Gatekeeper warnings
  - App launches normally
  - Existing data (dictations, meetings) is intact

- [ ] **Verify version:**
  ```bash
  defaults read /Applications/Skilled Transcriber.app/Contents/Info.plist CFBundleShortVersionString
  ```

---

## 7. RELEASE STAGING

- [ ] **Create a draft GitHub Release and upload the DMG**
- [ ] **Re-download the hosted draft DMG and verify it matches the local artifact**
  ```bash
  gh release download vX.Y.Z -p "Muesli-X.Y.Z.dmg" -D /tmp/muesli-release-verify --clobber
  shasum -a 256 dist-release/Muesli-X.Y.Z.dmg /tmp/muesli-release-verify/Muesli-X.Y.Z.dmg
  spctl -a -vv -t open --context context:primary-signature /tmp/muesli-release-verify/Muesli-X.Y.Z.dmg
  xcrun stapler validate /tmp/muesli-release-verify/Muesli-X.Y.Z.dmg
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
  muesli-native/.build/artifacts/sparkle/Sparkle/bin/generate_appcast \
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
  scripts/verify_update_flow.sh --version X.Y.Z --dmg dist-release/Muesli-X.Y.Z.dmg --require-notarized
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
  - The canonical release flow runs `brew livecheck --cask muesli` after the GitHub Release is published
  - It also runs `brew bump --cask --no-pull-requests muesli` to confirm BrewTestBot owns update PRs
  - Homebrew's BrewTestBot owns official cask bump PRs for `muesli` and opens them automatically about every 3 hours
  - If a PR does not appear after the next autobump cycle, investigate livecheck/autobump rather than using `brew bump-cask-pr`
  - Set `MUESLI_SKIP_HOMEBREW_CHECK=1` only when intentionally skipping the release-time livecheck

- [ ] **Verify the official cask install path if the cask changed shape**
  ```bash
  brew install --cask muesli
  ```

- [ ] **Verify the Homebrew CLI alias when the cask exposes the bundled binary**
  ```bash
  brew install muesli
  command -v muesli
  muesli transcribe --help
  ```

---

## 10. POST-RELEASE

- [ ] Verify GitHub Pages serves appcast: `curl -s https://muesli-hq.github.io/muesli/appcast.xml | head -5`
- [ ] Verify the GitHub Release page exposes the DMG you just uploaded
- [ ] Verify the upstream site page and its `llms.txt` metadata point to the newly published GitHub Release DMG
- [ ] Optional: install previous version and confirm Sparkle shows update prompt
