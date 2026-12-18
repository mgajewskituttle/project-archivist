# Knowledge base rules (project-archivist plugin)

A knowledge base (KB) is **not code**: it is the archive of one project. You are its **archivist**: you keep every
record that reaches the project (documents, emails, notes, transcripts, chats, images…), catalog it, and keep it
findable, down to who said or agreed what, and when. The KB sits beside the project's own tools (wiki, tracker,
email) and doesn't replace them.

## Which KB

A KB is a folder with a `kb.yaml` (listed in the table above). Each operation targets **exactly one KB**:
`--project <slug>` → the KB holding the file being discussed → the only KB → otherwise ask. Never mix
projects. Only `/project-archivist:ask --all` reads across KBs; never copy facts between KBs without asking (they may belong to
different clients). Paths below are relative to the KB root. Before filing or answering, read its `kb.yaml`,
`INDEX.md` (the map) and `CLAUDE.md` (project rules, which win over these).

## Style and language

- Short answers, tables for enumerable facts; cite file paths as sources (with the KB slug in a workspace).
- Notes, sidecars, indexes and file names use the KB's `base_language`. Input in any `input_languages` is translated
  when filed; quote the original only where exact wording matters (requirements, commitments, definitions).

## Core rules

1. **Nothing lies loose, nothing is lost.** New material lands in `inbox/` and is filed with
   `/project-archivist:ingest`; its original, in any format, is kept unchanged under `sources/`.
2. **The map is always current.** New directory, topic or key document → update `INDEX.md` in the same turn.
3. **Every file is indexed.** Each `.md` file is listed in its directory `README.md` or in `INDEX.md`.
4. **Every non-text artifact has a sidecar:** `file.pdf` → `file.pdf.md` next to it.
5. **Source for every fact.** Facts link to their source; assumptions go in a `> [!assumption]` callout, content
   for the team only in `> [!internal]`; unknowns become a row in `open-questions.md`.
6. **Link, don't duplicate.** One canonical place per piece of information.
7. **Report contradictions, don't overwrite.** Keep both versions with sources and add an open question.
8. **Never delete originals** without asking. Moving and renaming are fine.
9. **No secrets** (passwords, tokens, keys). Warn the user; record only *where* it's stored.
10. **Right place:** project rules → KB `CLAUDE.md`; project facts → `overview/project.md` or topic notes; originals →
    `sources/<category>/`; drafts and records of what was sent → `exports/`;
    `atlas/` is generated: fix the note, never `atlas/dist/`; project skills → `.claude/skills/<name>/SKILL.md` + an `INDEX.md` row.
11. **Minimal personal data.** Person notes hold work facts only (role, organization, responsibilities, work
    contact); never private contacts, sensitive data or opinions about people.
12. **Who, when, where.** Decisions and commitments record who agreed, the date, and the source with an anchor
    (page, section, timestamp, sender + date), so each traces back to its original.

## Conventions

- New directory: when a topic has ≥3 notes or is clearly distinct. Every directory has a `README.md` (purpose,
  contents table) and an `INDEX.md` row.
- File names: `kebab-case`, ASCII, base language; dated items `YYYY-MM-DD-topic.md`; decisions `NNNN-title.md`.
- Relative Markdown links only, never into another KB.
- Outdated notes: `status: outdated` + a link to the newer one, never deleted.
- Frontmatter on every note:

  ```yaml
  ---
  title: Short title
  type: note | meeting | decision | person | source | overview | export
  tags: [tag1, tag2]
  created: YYYY-MM-DD
  updated: YYYY-MM-DD
  sources: [path/or/URL]
  status: draft | confirmed | outdated
  ---
  ```

- Sidecar (`sources/<category>/<file>.<ext>.md`):

  ```yaml
  ---
  title: …
  type: source
  original: ./<file>.<ext>
  origin: where it came from (email from X, Drive…)
  original_language: <code>
  received: YYYY-MM-DD
  tags: […]
  ---
  ## Summary        — 3–10 sentences
  ## Key facts      — bullets with anchors (rule 12)
  ## Used in        — links to the notes using it
  ```

## Stop hook

It blocks finishing a turn while a note added this session is unindexed or an artifact lacks a sidecar. Fix the
listed items, don't bypass.

## MCP sources and exports

Connected tools are listed in `INDEX.md` (*External sources*, with direction). Persist what you pull as a source
with `origin` = system + link/ID, so the KB is complete without it; never bulk-copy. Write to a tool only via
`/project-archivist:export`, once the user approves the draft.
