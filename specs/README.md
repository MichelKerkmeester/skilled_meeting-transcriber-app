---
title: "Skilled Transcriber Meetings Spec Tracks"
description: "The two spec tracks: the system's own spec folders and your setup-specific notes."
trigger_phrases:
  - "Skilled Transcriber meetings specs"
  - "spec tracks"
---

# Specs

> Where the plans and records of changes to this system live.

---

## 1. OVERVIEW

`specs/` holds two tracks. `system/` is for the work on the system itself: the Skilled Transcriber app fork and the skill with its scripts and references. Its packets sit directly under `system/`, numbered `001` to `016` in creation order. It ships with the repository. `personal/` is for setup-specific notes about this one library, such as a filing decision or a local folder shape, and stays on your machine.

| Track | Holds | Tracked by git |
| --- | --- | --- |
| [`system/`](./system/) | The Skilled Transcriber app and skill packets | ✅ Yes |
| [`personal/`](./personal/) | Setup-specific notes about your library | ❌ No, only the READMEs and `.gitkeep` files |

---

## 2. STRUCTURE

```text
specs/
├── system/
│   ├── 001-skilled-transcriber-meetings-skill/   first packet (numbered by creation date)
│   ├── ...                          packets 002 to 016
│   └── z_archive/                   finished system spec folders
└── personal/
    └── z_archive/                   your finished or dropped setup notes
```

---

## 3. RELATED RESOURCES

| Resource | What it is |
| --- | --- |
| [`system/README.md`](./system/README.md) | The system's own track |
| [`personal/README.md`](./personal/README.md) | How to use your own track |
| [Skilled](https://github.com/MichelKerkmeester/skilled-agent-harness_spec-driven-loops) | The spec-driven agent framework behind both tracks |
