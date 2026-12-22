---
title: "Decision Record: Skilled Transcriber library open items"
description: "Operator decisions and their verbatim answers for this packet."
trigger_phrases:
  - "003-library-open-items operator decisions"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/003-library-open-items"
    last_updated_at: "2026-12-01T22:29:56.822Z"
    last_updated_by: "decision-record-writer"
    recent_action: "Recorded operator decisions"
    next_safe_action: "Review the recorded operator decisions"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "decision-record-writer"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Decision Record: Skilled Transcriber library open items

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | A meeting whose title names a colleague who did not take part belongs in Roadmap Planning. | Not stated. | None | references/history-and-open-items.md, references/filing.md |
| Q002 | A misheard name in transcripts is a known colleague, so the vocabulary maps it to that colleague. | Not stated. | None | assets/config-snapshot/custom-words.json, references/templates-and-vocabulary.md |
| Q003 | Build the post-meeting hook that files each new meeting by the filing rules and turn it on. | Not stated. | None | scripts/file_new_meeting.py, references/filing.md §5 |
| Q004 | Auto-export each meeting's notes to a local folder inside the Skilled Transcriber skill folder. | Not stated. | None | T007, spec.md |
| Q005 | The operator renames the daily parent folder to Daily and deletes an empty old daily folder in the app. | Not stated. | None | references/history-and-open-items.md open item 2 |
| Q006 | Compare models on three clips before any switch of the transcription model. | Not stated. | None | references/improving-meetings.md §4, open item 3 |
| Q007 | The export folder is meeting-notes/ at the top of the Skilled Transcriber Meetings folder. | Not stated. | None | T005, T007 |
| Q008 | Switch the meeting model to cohere-transcribe. Not carried out: Skilled Transcriber's source does not allow Cohere for meetings. | Not stated. | None | references/cli-capabilities.md, references/improving-meetings.md |
| Q009 | File the five unfiled meetings that match a rule and ask about the sixth. | Not stated. | None | T011 |
| Q010 | The Development folder should be excluded from MEGA sync. | Not stated. | None | spec.md |
| Q011 | Test whisper-large-turbo on the same three clips before choosing a meeting model. | Not stated. | Q008 | T012, references/improving-meetings.md |
| Q012 | The sixth unfiled meeting belongs in Roadmap Planning, beside an earlier one with the same title. | Not stated. | None | T011, references/history-and-open-items.md |
| Q013 | Keep ~/MEGA/.megaignore as it is: it already excludes the Skilled Transcriber folder. | Not stated. | Q010 | spec.md |
| Q014 | New meetings transcribe with parakeet-v3, and dictation keeps parakeet-unified. | It beat parakeet-unified on two of three clips and dropped no words, while cohere cannot run on meetings and Whisper turned one clip into German. | None | T013, spec.md |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision. The options are included so the record preserves the full offered choice set.

### Q001
<!-- source: claude:daa8b8f3-72c8-49b4-a6bb-05f20bd2f267:toolu_01Fspqx9XiWMH6yCnmjFUtv8:0 -->

Question:
```text
A meeting in Random names a colleague in its title, but that colleague is nowhere in the transcript, so the colleague's filing rule doesn't clearly apply. Where should it go?
```

Options:
```text
Roadmap Planning
Leave in Random
Another folder
```

Answer:
```text
Roadmap Planning
```

### Q002
<!-- source: claude:daa8b8f3-72c8-49b4-a6bb-05f20bd2f267:toolu_01Fspqx9XiWMH6yCnmjFUtv8:1 -->

Question:
```text
Transcripts write a name nobody on the team has. Who is that?
```

Options:
```text
It's a known colleague
Someone else
Not sure yet
```

Answer:
```text
It's a known colleague
```

### Q003
<!-- source: claude:daa8b8f3-72c8-49b4-a6bb-05f20bd2f267:toolu_01Fspqx9XiWMH6yCnmjFUtv8:2 -->

Question:
```text
Should a post-meeting hook file each new meeting by the rules in filing.md? Hooks are off unless you say yes.
```

Options:
```text
Not now (Recommended)
Yes, build it
```

Answer:
```text
Yes, build it
```

### Q004
<!-- source: claude:daa8b8f3-72c8-49b4-a6bb-05f20bd2f267:toolu_01Fspqx9XiWMH6yCnmjFUtv8:3 -->

Question:
```text
Should Skilled Transcriber auto-export each meeting's notes to a folder?
```

Options:
```text
Keep it off (Recommended)
Local vault folder
Google Drive folder
```

Answer:
```text
Local folder inside Skilled Transcriber skill
```

### Q005
<!-- source: claude:daa8b8f3-72c8-49b4-a6bb-05f20bd2f267:toolu_01C2gZo5pfoyscmRGfNWjxNv:0 -->

Question:
```text
Open item 6: rename the daily parent folder (it holds all four daily subfolders) and delete an empty old daily folder. Both are app steps only you can take. What do you want?
```

Options:
```text
Rename to 'Daily'
Keep the name
Leave both
```

Answer:
```text
Rename to 'Daily'
```

### Q006
<!-- source: claude:daa8b8f3-72c8-49b4-a6bb-05f20bd2f267:toolu_01C2gZo5pfoyscmRGfNWjxNv:1 -->

Question:
```text
Meetings transcribe with parakeet-unified-en (English only). On one 70 s clip, cohere-transcribe and parakeet-v3 did a bit better. The guide asks for 3+ clips from different meetings before switching. What next?
```

Options:
```text
Compare on 3 clips (Recommended)
Switch to cohere-transcribe
Keep parakeet-unified-en
```

Answer:
```text
Compare on 3 clips (Recommended)
```

### Q007
<!-- source: claude:daa8b8f3-72c8-49b4-a6bb-05f20bd2f267:toolu_01C2gZo5pfoyscmRGfNWjxNv:2 -->

Question:
```text
Auto-export goes to a local folder inside the Skilled Transcriber Meetings folder. Which path?
```

Options:
```text
export/meeting-notes/ (Recommended)
meeting-notes/
```

Answer:
```text
meeting-notes/
```

### Q008
<!-- source: claude:daa8b8f3-72c8-49b4-a6bb-05f20bd2f267:toolu_01HdTXewUmzja7Haiy1j46ee:0 -->

Question:
```text
Switch Skilled Transcriber's meeting transcription model? On four clips from four meetings, cohere-transcribe got the most company terms right. The current parakeet-unified misheard the company and product names. Cohere takes about 7 s per minute of audio, against under 1 s now. Only new meetings are affected.
```

Options:
```text
Switch to cohere-transcribe (Recommended)
Keep parakeet-unified
I'll switch it myself
```

Answer:
```text
Switch to cohere-transcribe (Recommended)
```

### Q009
<!-- source: claude:daa8b8f3-72c8-49b4-a6bb-05f20bd2f267:toolu_01HdTXewUmzja7Haiy1j46ee:1 -->

Question:
```text
Six meetings from before the hook are still unfiled. Five match a rule: two have a named colleague taking part and three are dailies. The sixth needs your call. File them now?
```

Options:
```text
File the five, ask on the sixth (Recommended)
Leave them
```

Answer:
```text
File the five, ask on the sixth (Recommended)
```

### Q010
<!-- source: claude:daa8b8f3-72c8-49b4-a6bb-05f20bd2f267:toolu_01HdTXewUmzja7Haiy1j46ee:2 -->

Question:
```text
meeting-notes/ is inside your MEGA folder, so MEGAsync uploads each exported meeting's notes. Keep it that way?
```

Options:
```text
Keep syncing
Exclude meeting-notes/ from MEGA
```

Answer:
```text
The whole development folder should be megs ignored
```

### Q011
<!-- source: claude:daa8b8f3-72c8-49b4-a6bb-05f20bd2f267:toolu_019rSM6QWnkyPHoyhiqJb1M3:0 -->

Question:
```text
Skilled Transcriber can't use cohere-transcribe for meetings: its source allows only the Parakeet, Whisper, Bodhan, Phonon, Apple Speech and Nemotron models. Of the models I tested, parakeet-v3 beat the current parakeet-unified on 2 of 3 clips: the company term right and no dropped words. But it keeps fillers like 'uh' and misheard one company word. What now?
```

Options:
```text
Test whisper-large-turbo first (Recommended)
Switch to parakeet-v3
Keep parakeet-unified
```

Answer:
```text
Test whisper-large-turbo first (Recommended)
```

### Q012
<!-- source: claude:daa8b8f3-72c8-49b4-a6bb-05f20bd2f267:toolu_019rSM6QWnkyPHoyhiqJb1M3:1 -->

Question:
```text
The sixth meeting (3 participants, the named colleague not among them) is unfiled. An earlier meeting with the same title sits in Roadmap Planning. Where does it go?
```

Options:
```text
Roadmap Planning
Random
Leave unfiled
```

Answer:
```text
Roadmap Planning
```

### Q013
<!-- source: claude:daa8b8f3-72c8-49b4-a6bb-05f20bd2f267:toolu_019rSM6QWnkyPHoyhiqJb1M3:2 -->

Question:
```text
Your ~/MEGA/.megaignore already excludes the Skilled Transcriber folder. It also excludes most of Development repo by repo, but it deliberately keeps two git-ignored asset folders synced: one in AI Systems and one in another project. Excluding all of Development stops backing those up. What do you want?
```

Options:
```text
Exclude all of Development
Keep as is
```

Answer:
```text
Keep as is
```

### Q014
<!-- source: claude:daa8b8f3-72c8-49b4-a6bb-05f20bd2f267:toolu_01Vg5a1ouV7YXYC6pGNdEzFM:0 -->

Question:
```text
Which meeting transcription model should Skilled Transcriber use for new meetings? Cohere can't be used for meetings, and Whisper turned one clip in three into German. Of the models meetings allow, parakeet-v3 beat the current parakeet-unified on 2 of 3 clips: it got the company term right and dropped no words. But it keeps fillers like 'uh' and misheard one company word.
```

Options:
```text
Switch to parakeet-v3 (Recommended)
Keep parakeet-unified
```

Answer:
```text
Switch to parakeet-v3 (Recommended)
```

<!-- /ANCHOR:operator-answers-verbatim -->
