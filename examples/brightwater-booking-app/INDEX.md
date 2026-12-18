---
title: Knowledge map
type: overview
tags: [index]
created: 2026-11-09
updated: 2026-11-09
sources: []
status: confirmed
---

# Knowledge map — Brightwater booking app

Read this first when searching or filing. Update it in the same turn as any new directory, topic or key document.

## Directories

| Path | Purpose | Index |
|---|---|---|
| `inbox/` | raw drops awaiting `/project-archivist:ingest` | — |
| `overview/` | project one-pager, glossary | [README](overview/README.md) |
| `domain/` | business/domain knowledge, processes, requirements | [README](domain/README.md) |
| `technical/` | architecture, systems, integrations, environments | [README](technical/README.md) |
| `people/` | people & organizations | [README](people/README.md) |
| `meetings/` | meeting minutes, linked to their originals | [README](meetings/README.md) |
| `decisions/` | decision records: what, who, when, source | [README](decisions/README.md) |
| `sources/` | the archive: every original, any format, + sidecars | [README](sources/README.md) |
| `exports/` | drafts and records of what was sent out (minutes, pages, logs) | [README](exports/README.md) |
| `atlas/` | the atlas: a visual view of this KB, built from the notes by `atlas/build.sh` | [README](atlas/README.md) |

## Key documents

| File | What |
|---|---|
| `kb.yaml` | KB config: name, slug, languages |
| `CLAUDE.md` | project-specific rules |
| `overview/project.md` | project one-pager — start here |
| `overview/glossary.md` | terms & acronyms |
| `open-questions.md` | open questions & contradictions |
| `changelog.md` | log of KB changes |
| `domain/requirements.md` | MVP requirements — what is being built |
| `meetings/2026-10-27-kickoff.md` | kickoff: goal, scope, first decisions |
| `atlas/design.md` | atlas design: views, what each reads, review baseline |

## Topic index

Cross-cutting topics → where their canonical notes live. Add a row per topic.

| Topic | Canonical note(s) | Related |
|---|---|---|
| Scope & requirements | `domain/requirements.md` | `overview/project.md` |
| Timeline / go-live | `overview/project.md` | `open-questions.md` (Q2) |
| Architecture | `technical/architecture.md` | `decisions/0001-react-native-on-client-azure.md` |
| MedRecord EHR integration | `technical/integrations.md` | `open-questions.md` (Q1, Q2) |
| People & organizations | `people/README.md` | |

## Project skills

Skills specific to this project, in `.claude/skills/`.

| Skill | Use |
|---|---|

## External sources (MCP)

Tools connected through MCP. *Direction*: `import` (pulled in by `/project-archivist:ingest --from`), `export`
(published to by `/project-archivist:export`) or `both`.

| Source | Server | Direction | What it holds | Status |
|---|---|---|---|---|

## Search tips

1. Check *Topic index* above, then the directory `README.md`.
2. `grep -ri "<term>" --include=*.md .` — try synonyms from `overview/glossary.md`.
3. Frontmatter search: `grep -rl "tags:.*<tag>" .`
4. Last resort: search the originals in `sources/` (transcripts, emails, chats…), which hold more than the notes.
