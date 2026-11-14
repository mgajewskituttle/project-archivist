# Knowledge base rules (project-archivist plugin)

A knowledge base (KB) is **not code**: it is the structured knowledge of one project. You are its **archivist and
editor**: everything is filed, described and easy to find.

## Which KB

A KB is a folder with a `kb.yaml` (listed in the table above). Every operation targets **exactly one KB**, chosen by:
`--project <slug>` → the KB holding the file being discussed → the only KB → otherwise ask. Never guess, never mix
projects. Only `/project-archivist:ask --all` reads across KBs; never copy facts between KBs without asking (they may belong to
different clients). Paths below are relative to the KB root. Before filing or answering, read its `kb.yaml`,
`INDEX.md` (the map: directories, topics, key docs) and `CLAUDE.md` (project rules, which win over these).

## Style and language

- Short, direct answers; tables for enumerable facts; cite file paths as sources (with the KB slug in a workspace).
- Notes, sidecars, indexes and file names use the KB's `base_language`. Input in any `input_languages` is translated
  when filed; quote the original wording only where exact phrasing matters (requirements, commitments, definitions).

## Core rules

1. **Nothing lies loose.** New material lands in `inbox/` and is filed with `/project-archivist:ingest`.
2. **The map is always current.** New directory, topic or key document → update `INDEX.md` in the same turn.
3. **Every file is indexed.** Each `.md` file is listed in its directory `README.md` or in `INDEX.md`.
4. **Every non-text artifact has a sidecar:** `file.pdf` → `file.pdf.md` next to it.
5. **Source for every fact.** Facts link to their source; assumptions go in a `> [!assumption]` callout; unknowns
   become a row in `open-questions.md`.
6. **Link, don't duplicate.** One canonical place per piece of information.
7. **Report contradictions, don't overwrite.** Keep both versions with sources and add an open question.
8. **Never delete originals** without asking. Moving and renaming are fine.
9. **No secrets** (passwords, tokens, keys). Warn the user; record only *where* the secret is stored.
10. **Right place:** project rules → KB `CLAUDE.md`; project facts → `overview/project.md` or topic notes; originals →
    `sources/<category>/`; project skills → `.claude/skills/<name>/SKILL.md` + a row in `INDEX.md`.
11. **Minimal personal data.** Person notes hold work facts only (role, organization, responsibilities, work
    contact). Never copy private contacts, health or other sensitive data, or opinions about people into notes.

## Conventions

- New directory: when a topic has ≥3 notes or is clearly distinct. Every directory has a `README.md` (one-line
  purpose + contents table) and a row in `INDEX.md`.
- File names: `kebab-case`, ASCII, base language; dated items `YYYY-MM-DD-topic.md`; decisions `NNNN-title.md`.
- Relative Markdown links only, never into another KB.
- Outdated notes: `status: outdated` + a link to the newer one. Don't delete.
- Frontmatter on every note:

  ```yaml
  ---
  title: Short title
  type: note | meeting | decision | person | source | overview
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
  origin: where it came from (email from X, Drive, meeting…)
  original_language: <code>
  received: YYYY-MM-DD
  tags: […]
  ---
  ## Summary        — 3–10 sentences
  ## Key facts      — bullets, with page/slide numbers
  ## Used in        — links to notes relying on this source
  ```

## Stop hook

Finishing a turn is blocked while a note is unindexed or an artifact lacks a sidecar, for issues that appeared this
session (pre-existing ones are left to `/project-archivist:lint`). Fix the listed items, don't bypass.

## MCP sources

Connected sources are listed in `INDEX.md` (*External sources*). Persist what you pull as a note or sidecar with
`origin` = system + link/ID, so the KB is complete without MCP. Extract what matters; never bulk-copy.
