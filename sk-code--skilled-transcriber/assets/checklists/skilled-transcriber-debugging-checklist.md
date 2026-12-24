---
title: "Skilled Transcriber Debugging Checklist"
description: "Step-by-step checklist for diagnosing a Skilled Transcriber gate, build or app failure before changing code."
trigger_phrases:
  - "skilled transcriber debugging checklist"
  - "Skilled Transcriber gate failure investigation"
  - "root cause before fix app"
  - "debugging checklist"
importance_tier: normal
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Debugging Checklist

Use this checklist for a failing gate, build, checker or app behaviour. Read the evidence before changing a line.

---

## 1. OVERVIEW

### Purpose

Keep investigation ordered: capture the exact symptom, reproduce it, trace the cause to its source and fix one cause at a time.

### Usage

Copy the boxes into the session notes or tick them as you go. Stop and escalate when the same symptom survives three fixes.

---

## 2. CAPTURE THE EVIDENCE

- [ ] Read the failing command and its full output, not the last line alone
- [ ] Read the gate log `head=<sha>` line and the last `gate exit=` line
- [ ] Named every failed suite and whether it passed when rerun alone with a filter of its type name
- [ ] Read the `ok` line or the failing check from the build log
- [ ] Confirmed the cache path and working tree hold the commit under test
- [ ] Checked no Swift file is newer than the log or staged binary

---

## 3. REPRODUCE AND ISOLATE

- [ ] Reproduced the failure on the same commit and app lane
- [ ] Checked `git log -5` and `git diff` for the recent change
- [ ] Confirmed whether the failure survives a clean filter or a single suite rerun
- [ ] Confirmed whether the failure is a shared-scratch conflict or a real regression
- [ ] Checked the LocalVQE runtime, xcodegen and full Xcode when the build failed

---

## 4. TRACE THE CAUSE

- [ ] Stated the failing behaviour in one sentence
- [ ] Named the file and line where the symptom starts
- [ ] Checked callers, tests, fixtures and generated metadata that share the contract
- [ ] Distinguished confirmed readings from inference
- [ ] Made one hypothesis and the probe that would disprove it

---

## 5. FIX AND RECHECK

- [ ] Fixed the producer of the symptom, not only where it surfaced
- [ ] Kept the change inside the scoped files
- [ ] Added or updated the test that fails without the fix
- [ ] Reran the narrow check first, then the full gate twice when app code changed
- [ ] Never repaired user data or read a forbidden path while debugging
- [ ] Stopped and reported after three failed fixes for the same symptom
