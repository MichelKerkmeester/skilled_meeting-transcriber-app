---
title: "Skilled Transcriber History Skills"
description: "The Chat slash picker, the five built-in history skills, their tags and scope rules, and the read-only CLI commands external agents use."
trigger_phrases:
  - "history skills"
  - "slash skills"
  - "skilled transcriber skills"
  - "follow-ups skill"
  - "muesli-cli history sample"
importance_tier: normal
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber History Skills

Open this when a user asks about the slash skills in Chat, how a meeting question is scoped, or which read-only CLI commands an external agent may use for the same tasks.

---

## 1. OVERVIEW

### Purpose

Describes how Chat selects a skill, what each built-in skill answers, and how external agents read the same bounded history evidence without installing anything.

### When to Use

- Explaining `/` skills, `$follow-ups` tags or how a skill is chosen in an untagged chat.
- Checking what "last week" or a meeting-only follow-up covers.
- Answering how an external agent discovers a skill and samples history.

### Core Principle

A skill adds instructions, not data access: only registered tools execute and the selected scope and evidence revisions still decide an answer.

### Key Sources

- [`muesli-history-skill.swift`](../../app/muesli-native/sources/muesli-core/muesli-history-skill.swift): the five `MuesliHistoryTask` built-ins and the shared instructions.
- [`muesli-skill-query.swift`](../../app/muesli-native/sources/muesli-native-app/muesli-skill-query.swift): slash discovery, the `$id` tag and display conversion.
- [`muesli-history-access.swift`](../../app/muesli-native/sources/muesli-core/muesli-history-access.swift): bounded sampling and revision revalidation.
- [`history-command.swift`](../../app/muesli-native/sources/muesli-cli/history-command.swift): `skills list/get` and `history sample/read`.
- [`cli-capabilities.md`](../cli-capabilities.md): every `muesli-cli` command, its verdict and the sources each accepts.

Taken from `app/docs/history-skills.md` on 2026-12-04.

---

## 2. SLASH PICKER AND TAGS

Type `/` in Chat, then click a skill or use the arrow keys and Return to insert its tag. The composer shows the skill name in bold with an underline. For example, select **Possible follow-ups**, type "What did I promise yesterday?" after the **Follow-ups** label, and send. Copying the full tag preserves its portable `$follow-ups` form. An explicit tag selects the skill to load. In an untagged chat, the model can choose a relevant skill from the catalog through `read_skill`. Loading instructions grants no additional data access. The model requests a day of history or the most recent meetings, then can inspect excerpts and cite them. The dedicated daily recap uses the date shown on its page. Project brief needs a topic. The answer is a normal saved Chat turn. A follow-up can rewrite that answer in the same conversation, including after reopening it from Recent chats.

---

## 3. SCOPES AND BUILT-IN SKILLS

Ask "Which meetings did I have last week?" directly in a new chat, or choose **Find meetings** to look up a title. "Last week" means the previous calendar week in the local time zone. An explicitly chosen meeting or folder still limits results.

For meeting-only follow-ups, type **Follow-ups** "for my last 3 meetings." The skill selects the latest saved meetings across days (up to ten), within any chosen folder, meetings or date range. An otherwise unscoped new draft uses that request to select recent meetings for this run only. Recap source preferences apply to the Recap page; Chat uses the scope of the conversation.

The shared built-ins are Daily recap, Resume my work, Project brief, Possible follow-ups and Find meetings. They use sampled evidence and describe possible actions without executing them. Source changes or deletions invalidate generated results. Hosted models receive selected text, not screenshots; local models follow the configured local provider.

---

## 4. MEETING TEMPLATES IN THE PICKER

Meeting summary templates also appear in Chat's slash picker. Search by name, press Return to insert the skill, then send the prompt. **New skill…** opens the shared template editor. Saving inserts the new skill into the draft and makes it available for future meeting summaries. Right-click a skill to duplicate it or edit a personal one. **Import…** previews a Markdown file for editing before saving its instructions. Imported scripts, tools and supporting files are unavailable. Personal skills use the existing custom template configuration in the selected app lane. Meetings keep the template snapshot used to generate their notes.

---

## 5. EXTERNAL AGENTS AND CLI

Discover tasks and read the common skill:

```sh
muesli-cli skills list
muesli-cli skills get resume-work
muesli-cli skills get muesli-history --markdown
```

To install for an external agent, save the last command's Markdown output as `SKILL.md` inside that agent's supported skill directory. The CLI does not edit agent configuration or install anything automatically. It must be available on that agent's PATH; `muesli-cli spec` provides all usage and examples.

Retrieve the same bounded evidence used by app tasks:

```sh
muesli-cli history sample \
  --from 2026-11-04T00:00:00+05:30 \
  --until 2026-11-05T00:00:00+05:30 \
  --sources meetings,dictations --query Orion
muesli-cli history read dictations 42
```

The sample is deliberately partial and cannot establish that nothing else happened that day. Optional history reads return at most 16 KB and explicitly flag truncation. An external agent must re-read source IDs and compare revisions before making claims from a prior sample; missing or changed evidence must not be replaced with stale text. Full meeting content is available with `meetings get`. Use `--support-dir` on history commands to select a dev app's data directory.

CLI requests run retrieval only. The external agent uses its own model to execute the task instructions. They do not run the app's configured hosted model, launch the app, change capture settings or execute suggested follow-ups.

### Rules for this skill

- **Read-only commands only:** `skills list`, `skills get`, `history sample` and `history read` are allowed under [`cli-capabilities.md`](../cli-capabilities.md) §3.
- **Never run screen commands:** A session never runs a `time-turner` or `captures` command; both are off by decision.
- **Operator yes:** `transcribe --save-meeting`, `transcribe --summarize` and `model-terms --accept` wait for the operator's yes.

---

## 6. RELATED RESOURCES

- [`meeting-chat-architecture.md`](./meeting-chat-architecture.md): the task runner, chat permissions and evidence rules behind these skills.
- [`cli-capabilities.md`](../cli-capabilities.md): the full CLI command table and verdicts.
- [`system-map.md`](../system-map.md): where history and meeting data live.
