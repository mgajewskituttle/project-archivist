---
name: ingest
description: Process new material into a project knowledge base — classify, file, rename, create sidecars, extract facts into notes, update indexes. Use when the user drops files into a KB's inbox/, pastes a document, or says "add/process this".
argument-hint: "[--project slug] [path | pasted text | --from <MCP source> <item or query>]  (default: everything in inbox/)"
---

# Ingest

Input: `$ARGUMENTS` — a path, pasted text, an item from a connected tool (`--from <source>`), or empty (= all
files in `inbox/`). Material from one meeting → `/project-archivist:meeting` does the minutes.

**From a connected tool** (a Confluence page, an email thread, a Drive file, a ticket…): the source must be a row in
`INDEX.md` *External sources* with direction `import` or `both`. Fetch only the items named or matched (several
matches → list them and ask); save each one under `sources/<category>/` as it was fetched (`.md` for text, the file
for attachments), with `origin` = system + link/ID and the fetch date, then process it like any other item. Pages
this KB exported (`exported_to` in `exports/`) are not re-imported as new knowledge: compare them with the export
and record edits made outside as an update or a conflict.

Choose the KB per the rules (*Which KB*): the KB whose `inbox/` holds the file, else `--project`, else the only KB,
else ask. Empty input in a workspace → process the `inbox/` of every KB, each into its own KB. Read `INDEX.md` first.

**Already filed?** For a file input, first run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/find-duplicates.sh" "<KB path>"`
(copy the file into `inbox/` first if it is elsewhere). Each `- DUPLICATE: a = b` line is one set of byte-identical
files, filed copies first. An inbox file identical to one under `sources/` is already in the KB: don't file it again or
re-extract facts; report it as `duplicate of <path>` and ask before deleting the inbox copy (rule 8). Several identical
files in `inbox/` → ingest one, treat the rest the same way. Content hashes catch exact copies only: a new version or
a re-export of a filed document is ingested normally (step 5 updates the existing notes; differences are conflicts).

## Per item

1. **Read** it fully. Determine type and original language. How, by format:

   | Format | How to read |
   |---|---|
   | Text, Markdown, CSV, JSON, PDF, images | read directly; long PDFs in page ranges until done |
   | Transcripts and subtitles (`.vtt`, `.srt`, `.txt`), chat or ticket exports | read directly, in chunks if long; keep speaker names and timestamps, they are the anchors (rule 12) |
   | Office (`.docx`, `.xlsx`, `.pptx`), `.odt`, `.eml`, `.msg`, `.html` | a document skill if one is available, else a converter already installed (`pandoc`, `textutil`, `pdftotext`, `python3`); never install tools without asking |
   | Archive (`.zip`, `.tar`…) | list the contents and ask before extracting; extracted files go to `inbox/` and are ingested one by one |
   | Audio, video | a transcription tool already installed (e.g. `whisper`), never one installed without asking; write the result as `<file>.transcript.md` next to the recording (`type: source`, `origin: transcribed with <tool>`) and link it from the sidecar. No tool → **unreadable** |
   | Password-protected or corrupt files, unknown binaries | **unreadable** — see below |

   **Unreadable or only partly read** → never guess the content. Still file it (step 3) and write a stub sidecar: the
   *Summary* says `Not read: <reason>` (or which pages/sheets were read), *Key facts* holds only what is certain
   (file name, size, date, `origin`). Add a row to `open-questions.md` asking for a readable version (transcript,
   export, unlocked copy) — never ask for a password. Mark it `not read` in the report.
2. **Classify.** Any kind of material is accepted. Its original always goes to `sources/<category>/` (pick or create
   a fitting category: `specs`, `email`, `notes`, `transcripts`, `chats`, `diagrams`…); what it contains goes to:

   | Content | Knowledge goes to |
   |---|---|
   | Meeting material (notes, transcript, recording, chat log) | minutes `meetings/YYYY-MM-DD-topic.md` |
   | Decision | `decisions/NNNN-title.md` |
   | Person / organization info | `people/<name>.md` |
   | Domain / technical content | `domain/` or `technical/` notes |
   | Project goals, scope, dates | `overview/project.md` |

   One item can feed several of these (an email can hold a decision, a person and a date).
3. **File** it: move (don't copy) out of `inbox/` into `sources/<category>/`, rename to `kebab-case` in the base
   language (dated items `YYYY-MM-DD-topic.<ext>`). Keep the original content untouched. Pasted text is saved there
   too, as `.md`, with `origin: pasted in conversation YYYY-MM-DD`, so the full wording stays searchable.
4. **Sidecar** for non-`.md` files — template in the rules. Written in the base language.
5. **Extract knowledge** into topic notes:
   - Search for an existing canonical note first (`grep`); update it rather than create a duplicate.
   - Every fact links to its source. Assumptions → `> [!assumption]`.
   - New terms → `overview/glossary.md`. People → `people/`, work facts only (rule 11): take role, organization and
     work contact; leave private numbers, addresses and other personal details from signatures or emails in the
     original. Sensitive data about a person in a source (health, private life) → don't extract it; mention in the
     report that the original contains it.
   - Project-level facts (goals, scope, dates) → `overview/project.md`.
   - Meeting material → minutes: attendees, decisions, action items (who, what, due), open points. Each decision and
     action links to the original with an anchor (timestamp, section, page). Keep minutes short: the original keeps
     everything else and stays searchable.
   - Decisions a source records as agreed (e.g. a meeting's *Agreed* list, an email confirming a change, in any
     language) → a `decisions/NNNN-title.md` record each (`status: confirmed`, linked from the minutes or note), not
     only a bullet. Record *Date*, *Decided by* and *Source* with an anchor (rule 12); if the source doesn't say who
     agreed, write `not recorded` instead of guessing. Proposed or unapproved changes are not decisions → step 6.
   - Commitments ("X will send Y by Friday") → action items with who, what, due date and an anchor, in the minutes
     or the note of the source.
   - KB with an atlas: fill the front-matter fields `atlas/design.md` *Fields* asks for, on the notes you write.
6. **Questions & conflicts** → rows in `open-questions.md`. Never silently overwrite conflicting facts.
7. **Index**: add each new file to its directory `README.md`; new directory/topic → `INDEX.md`.
8. **Log**: one row in `changelog.md`.

Uncertain classification → pick the most sensible place and say so. Don't ask per file.
Material that clearly belongs to a different project → don't file it; tell the user which KB it fits.

## Report (to user)

Short table only (add a *KB* column in a workspace):

| Item | Filed as | Notes updated | New questions |
|---|---|---|---|
