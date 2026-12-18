---
name: meeting
description: File the material of one meeting or call — notes, a transcript, subtitles, a recording, a chat log, an email recap, in any language — and write its minutes in a project knowledge base, with decisions, action items, open points and new people, each anchored to the original. Use when the user shares or drops material from a meeting, call or workshop, or asks for minutes.
argument-hint: "[--project slug] [path | pasted text | MCP reference] [--date YYYY-MM-DD] [--title topic]"
---

# Meeting

Input: `$ARGUMENTS` — one or more files, pasted text, or a reference to an MCP source (e.g. a calendar event, a
recording's transcript in a connected tool), all about **one** meeting. Several meetings → one run per meeting.

Filing works as in ingest; everything needed is here, so don't open other skills' files:

- **KB:** per the rules (*Which KB*): the KB whose `inbox/` holds the file, else `--project`, else the only KB, else
  ask. Read its `INDEX.md`.
- **Already filed?** For a file, run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/find-duplicates.sh" "<KB path>"`. A
  `- DUPLICATE:` line pairing it with a file under `sources/` → it is already in the KB: say so, don't file it again,
  ask before deleting the inbox copy.
- **Read** it fully: transcripts and subtitles (`.vtt`, `.srt`, `.txt`) and chat exports directly, keeping speakers
  and timestamps; Office files with a document skill or an installed converter; audio or video only with a
  transcription tool already installed (never install one), otherwise file it unread with a stub sidecar and an open
  question asking for a transcript.
- **File** each original: move it out of `inbox/` into `sources/<category>/` (`transcripts`, `notes`, `chats`,
  `recordings`…) as `YYYY-MM-DD-topic.<ext>`, content unchanged; pasted text is saved there as `.md`. Non-`.md`
  originals get a sidecar `<file>.md` (template in the rules).
- **Index and log:** every new file in its directory `README.md`, new topics in `INDEX.md`, one row in `changelog.md`.

This skill adds what makes the minutes: structure, anchors and follow-up.

## 1. Identify the meeting

Date, title, attendees (with roles from `people/`), purpose — from the material; `--date`/`--title` win. Unknown
date → ask; unknown attendees → `not recorded`. Several pieces of material (e.g. a transcript and someone's notes) →
file each, and write one set of minutes that links all of them.

## 2. Minutes

`meetings/YYYY-MM-DD-topic.md`, `type: meeting`, `sources:` = the originals. Short: the originals keep the rest.

```markdown
# <Title> — YYYY-MM-DD

<Where/how, length>. Originals: [transcript](../sources/…), [notes](../sources/…).

| Attendee | Role |
|---|---|

## Purpose
## Discussed          — one or two lines per topic, linked to the topic note it updates
## Decisions          — each: what, who agreed, anchor; → decisions/NNNN-title.md
## Action items       — table: who, what, due, anchor, result
## Open points        — each → a row in open-questions.md
```

**Anchors** (rule 12) point to the exact place in the original: a timestamp `[00:14:32]` in a transcript or
recording, a section or bullet in notes, a message time in a chat, sender + date in an email. Quote the original
wording (translated if needed, original in quotes) for commitments, dates and numbers.

## 3. Decisions, actions, knowledge

- Each decision agreed in the meeting → `decisions/NNNN-title.md` with *Date*, *Decided by*, *Source* + anchor,
  linked both ways. A decision that changes an earlier one → mark the old record `superseded by NNNN`, keep it.
- Proposals, disagreements, "let's think about it" → not decisions; open points.
- Action items carry who, what and due date. An item that closes an earlier meeting's action → update that row's
  *Result* with a link.
- A meeting that answers an open question → set it `answered` with the anchor; a contradiction with earlier
  knowledge → keep both (rule 7).
- New facts → their topic notes (update the canonical note, don't duplicate; project dates and scope →
  `overview/project.md`); new people → `people/` (work facts only, rule 11).
- KB with an atlas: fill the front-matter fields `atlas/design.md` *Fields* asks for, on the notes you write.

## 4. Report and offer export

Short table: minutes file, originals filed, decisions, action items, open points. Then offer, in plain words, to
draft a summary of the meeting for the client or the team (the export skill).
