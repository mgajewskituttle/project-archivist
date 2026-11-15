---
name: export
description: Turn knowledge from a project knowledge base into documentation for people outside it — client call minutes, wiki/Confluence pages, a decision log, a status summary — as a reviewed draft, and on approval publish it to a connected tool through MCP (or leave it as a file). The KB records what was sent where. Use when the user wants to send minutes, write or update a Confluence page, share a decision log or status, or "export/publish" anything from the KB.
argument-hint: "[--project slug] <minutes|page|decision-log|status> <scope: meeting date, topic, period> [--to <source>] [--audience client|internal] [--lang code]"
---

# Export

Input: `$ARGUMENTS`. The KB stays the archive; the export is what people outside it read, in the tool they already
use. Never invent: everything in an export comes from the KB.

## 1. Settle what, for whom, where

Choose the KB per the rules (*Which KB*), read `INDEX.md`, `kb.yaml` and `CLAUDE.md`. Ask only for what is missing,
in one question:

| Setting | Default |
|---|---|
| Kind | from the request: `minutes` (summary of a call or meeting), `page` (an article on a topic), `decision-log`, `status` (where the project stands) |
| Scope | the meeting (date or file), topic, or period the export covers |
| Audience | `client` (anyone outside the team), unless the user says `internal`. Who "we" and "the client" are: *Our side* and *Client / sponsor* in `overview/project.md`; empty → ask, and fill them in |
| Language | `--lang`, else `export_language` in `kb.yaml`, else `base_language` |
| Destination | `--to <source>`: a row in `INDEX.md` *External sources* with direction `export` or `both`; none → a file only |

A destination that isn't in *External sources*, or whose MCP server isn't connected → say so; offer a file-only
export and, if the user wants, add the source row (status `not connected`).

## 2. Gather

Read the notes in scope and follow their links: for `minutes` the meeting's minutes, its decisions and action items;
for `page` the topic notes in the *Topic index*; for `decision-log` `decisions/`; for `status` `overview/project.md`,
recent `meetings/` and `decisions/`, open action items and `open-questions.md`. Go to originals in `sources/` only to
check exact wording. List every file used: it becomes `sources:` of the export.

Earlier exports of the same scope in `exports/` → this is an update: start from it, show what changed.

## 3. Draft

Structure, unless the KB has its own in `exports/templates/<kind>.md` (follow that one):

| Kind | Sections |
|---|---|
| `minutes` | date, attendees, purpose · decisions (who agreed) · action items (who, what, due) · open points / next steps |
| `page` | one-paragraph summary · sections by sub-topic · decisions that shaped it · open points |
| `decision-log` | table: no., date, decision, decided by, status, link (to the external page, if the decision was published) |
| `status` | summary · done since the last status · next · risks and blockers · decisions needed |

Audience `client` — filter before writing:

- leave out `> [!internal]` and `> [!assumption]` content, anything `CLAUDE.md` marks internal, internal-only action
  items, people's personal details, and secrets (rule 9);
- unresolved conflicts and open questions → "to be confirmed", without the internal discussion;
- no KB paths or relative links (they mean nothing outside); cite sources by name and date ("requirements spec
  v0.3, p. 2", "call of 18 Nov") where the reader needs them;
- write in the export language, in plain prose suited to the tool (headings and tables carry over to wiki pages).

Audience `internal` keeps everything, with assumptions and conflicts still labelled.

Save the draft as `exports/YYYY-MM-DD-<kind>-<topic>.md` (base-language file name, content in the export language):

```yaml
---
title: …
type: export
kind: minutes | page | decision-log | status
audience: client | internal
language: <code>
tags: […]
created: YYYY-MM-DD
updated: YYYY-MM-DD
sources: [notes the export was built from, relative to this file: ../meetings/…]
status: draft | sent | outdated
exported_to: ""        # system + page ID / URL / draft ID, once published
exported_on: ""        # YYYY-MM-DD, once published
---
```

Add it to `exports/README.md`. A KB without `exports/` (made before plugin 0.4.0) → create it with a `README.md`
(purpose + contents table) and a row in `INDEX.md` *Directories*; a missing *Direction* column in *External
sources* → add it.

## 4. Review

Show the draft (or, for an update, the changes) and say exactly what publishing will do: system, location (space,
parent page, recipients), create or update, and what was left out for the audience. **Publish only after the user
explicitly approves**, in this turn. Edits requested → change the draft and show it again.

## 5. Publish

- **Wiki / docs (e.g. Confluence):** create the page, or update the page in `exported_to` if this export was sent
  before (never overwrite a page you didn't create from this KB without asking). Use the MCP server's own tools.
- **Email:** create a **draft** to the recipients the user named; send only if the user explicitly says send.
- **No destination:** the file in `exports/` is the result; tell the user where it is.

Then set `status: sent`, `exported_to`, `exported_on` in the export file. The tool fails → keep `status: draft`, report
the error, don't retry with other tools.

## 6. Log

Row in `changelog.md`: kind, scope, destination. Publishing never changes notes; if writing the export surfaced a gap
or a conflict, add it to `open-questions.md`.

Reply: one short table — export file, destination, status, what was left out for the audience.
