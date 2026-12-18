---
name: ask
description: Answer a question about a project strictly from its knowledge base, citing file paths; searches notes first and the archived originals (documents, emails, transcripts, chats…) as a last resort, and answers who agreed what and when. With --all, across every KB in the workspace. Use when the user asks what is known about a project, a person, a system, a decision, or when and by whom something was said or agreed.
argument-hint: "[--project slug | --all] <question>"
---

# Ask

Question: `$ARGUMENTS`

1. **Scope:** `--all` → every KB in the session; otherwise one KB, chosen per the rules (*Which KB*).
2. Per KB in scope: read `INDEX.md` (topic index, directory `README.md`s). A built atlas
   (`atlas/dist/atlas.json`) maps items and their relations to notes: use it to find where to read, never as a
   source to cite. When `atlas/design.md` *Published* has a URL, you may link the item too (`<url>#<item id>`).
3. **Search in tiers**, with terms in the KB's `base_language` + synonyms from `overview/glossary.md` (translate the
   question's terms if it is in another language; for originals, also search in their `original_language`). Stop at
   the first tier that answers fully; go deeper when it doesn't, or when exact wording, who or when matters:

   | Tier | Where | How |
   |---|---|---|
   | 1. Notes | topic notes, `overview/`, `people/`, `open-questions.md` | `grep -ri`, then read the matches |
   | 2. Record of agreements | `decisions/`, `meetings/` (minutes), `exports/` (what was sent out) | read the matching records and their anchors |
   | 3. Summaries of originals | sidecars in `sources/` | `grep -ri` on `*.md` under `sources/` |
   | 4. **Originals (last resort)** | every original under `sources/`: transcripts, emails, chats, notes, documents | `grep -ri` text formats; for PDFs and Office files, read those whose sidecar or date fits; read around each hit |

4. **What was shared.** "We" and "the client" are *Our side* and *Client / sponsor* in `overview/project.md`.
   "Did we tell the client X?" → `exports/` with `status: sent` (`exported_to`,
   `exported_on`); not in any sent export → say so, and where X is recorded instead.
5. **Who and when.** For "who agreed / said / decided X, and when": answer with person, date and source with an
   anchor (page, timestamp, section, sender + date). If it changed over time, give a dated timeline, oldest first.
   A source that doesn't say who → `not recorded`, never a guess.
6. Answer **only** from the KB(s):
   - Short. Tables for enumerable facts. With `--all`, add a *Project* column.
   - Cite paths for every claim: `(domain/x.md)`; with `--all`: `(slug: domain/x.md)`; add the anchor for originals
     (`sources/transcripts/2026-11-18-steering.vtt [00:31:05]`).
   - Say where it was found when that matters: only in an original → `Only in the original, not in the notes or
     minutes.` and offer to add it to the right note with `/project-archivist:capture`; recorded but in no sent
     export → `Recorded, but not in anything sent out.`
   - Flag `status: draft|outdated` notes and `[!assumption]` content as such.
   - Conflicting sources → show both.
7. Not found in any tier → say `Not in the knowledge base.` and offer to add the question to that KB's
   `open-questions.md`. Unread originals (stub sidecars, `not read`) may hold it: name them. General knowledge may be
   added only if clearly labeled as *not from the KB*.

Answer in the language of the question.
