---
name: lint
description: Audit knowledge-base integrity — unindexed files, missing sidecars, broken links, missing frontmatter, duplicates, stale inbox, map drift, stale questions, leaked secrets, decisions without who/when/source, meetings without minutes, out-of-date exports. Use when the user asks to check/clean up a KB or every KB in a workspace.
argument-hint: "[--project slug] [fix]"
---

# KB lint

Scope: `--project` → that KB; otherwise every KB in the session (one report section per KB).

## Checks

1. **Script:** `bash "${CLAUDE_PLUGIN_ROOT}/scripts/check-index.sh" --full "<KB or workspace path>"` → unindexed
   files, missing sidecars, broken links.
2. **Config:** `kb.yaml` has `kb, name, slug, created, base_language, input_languages` (`export_language` optional); slug is unique in the workspace.
3. **Frontmatter:** every note (except `README.md`, top-level files) has `title, type, tags, created, updated, sources, status`.
4. **Inbox:** `inbox/` non-empty (ignore `.gitkeep`).
5. **Map drift:** directories on disk vs `INDEX.md` *Directories* table; topic index rows point to existing files;
   skills in `.claude/skills/` vs *Project skills* table.
6. **Duplicates:** notes with near-identical titles/topics; identical originals from
   `bash "${CLAUDE_PLUGIN_ROOT}/scripts/find-duplicates.sh" "<KB or workspace path>"` (`- DUPLICATE: a = b`, `med`;
   in fix mode, list them and ask which copy to keep).
7. **Language:** notes/file names not in the base language or with non-ASCII file names.
8. **Stale:** `open-questions.md` rows `open` > 30 days; notes `draft` > 30 days.
9. **Secrets:** `perl "${CLAUDE_PLUGIN_ROOT}/scripts/find-secrets.pl" "<KB path>"` → `path:line: kind — masked value`
   (known key formats, `password=…`-style assignments, credentials in URLs; placeholders are skipped). Report each hit
   as `high`; never print the unmasked value. In fix mode, don't edit originals in `sources/` — list them and ask;
   in notes, replace the value with where the secret is stored (rule 9).
10. **Orphans:** sidecars whose original is missing; sources not referenced in any note's *Used in*.
11. **Cross-project links:** links that leave the KB root.
12. **Who, when, where** (rule 12): decision records without *Date*, *Decided by* or a *Source* that links an
    original, and minutes whose decisions or action items have no anchor → `med`. *Decided by* `not recorded` is a
    known gap, not an error → one `low` row listing those records.
13. **Meetings without minutes:** originals that record a meeting (transcripts, meeting notes, recordings with a
    transcript) not linked from any `meetings/` note.
14. **Exports:** `status: sent` but a note in its `sources:` was `updated` after `exported_on` → the published
    version may be out of date (offer `/project-archivist:export` to update it); `status: draft` older than 14 days;
    `sent` without `exported_to`; an `exported_to` source missing from `INDEX.md` *External sources*.
15. **Atlas** (KB has `atlas/build.sh`): `bash atlas/build.sh --out "<temp dir>"` → each `- SKIPPED:` line is a
    `low` row (the note lacks what the atlas design needs); the build failing is `med`. Lint never redesigns.

## Output

| KB | Severity | File | Issue | Fix |
|---|---|---|---|---|

Severity: `high` (secrets, broken links, missing sidecar, cross-project links), `med` (unindexed, frontmatter, config, map drift, who/when/where, sent export out of date), `low` (stale, style, old drafts, meetings without minutes).

## Fix mode

If `fix` is given: apply mechanical fixes (indexing, frontmatter stubs, sidecar stubs, map rows, renames + link updates).
Content decisions (merging duplicates, resolving conflicts, deleting) → list and ask. Log fixes in each KB's `changelog.md`.
