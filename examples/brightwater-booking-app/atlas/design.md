---
title: Atlas design
type: note
tags: [atlas]
created: 2026-12-17
updated: 2026-12-17
sources: [../INDEX.md]
status: confirmed
---

# Atlas design

Made by `/project-archivist:atlas` (plugin 0.5.0) for a small KB in its first month: one spec, one architecture
sketch, one meeting, one decision, six people and organizations. Every view is small, so forms are simple; nothing
here needs a graph layout.

## Views

| View | Form | Kinds | Relations drawn | Reads | Why this form |
|---|---|---|---|---|---|
| Systems | columns | component, integration | talks to | `technical/architecture.md` *Component* table; `technical/integrations.md` `##` sections | 5 components and 2 external systems: the "talks to" chain is the architecture at a glance |
| Scope | columns | requirement, integration | relies on | `domain/requirements.md` *ID* tables; integration rows that name FR/NFR ids | shows which requirements depend on a system outside our control (the MedRecord freeze) |
| Who's who | columns | person, organization | works for | `people/*.md`: *Organization* row; tag `organization` marks an organization | two sides, client and vendor; 6 cards, so no graph |
| Meetings and decisions | timeline | meeting, decision | decided at | `meetings/YYYY-MM-DD-*.md`, `decisions/NNNN-*.md` *Date* row | the project's history in order |
| Open questions | table | question | — | `open-questions.md` table | statuses and owners scan best as a table; internal edition only |
| Glossary | table | term | — | `overview/glossary.md` table | |

Also extracted, shown in the detail panel: person *attended* meeting, question *about* note, term *defined in* note.

## Fields

No new front-matter fields: every relation already has a home in the notes (tables and links).

## Look

The template's survey-sheet look, unchanged: no brand colours are recorded in the notes, and a calm map palette
(cool grey-green paper, navy ink) suits a clinic booking project. Kind colours are the template's defaults in view
order, so the Systems view reads blue for our components and green for the client's external systems. Fonts:
Bahnschrift or DIN for labels, Sitka or Charter for prose.

## Audience

- `internal` (default): everything except `outdated` notes; drafts and assumptions are marked.
- `client`: no open questions; no notes tagged `internal`; no `> [!internal]` or `> [!assumption]` content.
  Requirements, components, integrations and the glossary are shown although `draft`: they come from the client's
  own spec and are marked draft. Person cards show role and organization only, never contacts.

## Published

Not published. Build locally (`bash atlas/build.sh`) or in CI.

## Changes

| Date | Change | Trigger |
|---|---|---|
| 2026-12-17 | first design | — |

## Baseline

The shape this design was made for; `atlas-review.pl check` compares against it.

```json atlas-baseline
{
  "groups": {
    "dir:decisions": {"covered":1,"notes":1},
    "dir:domain": {"covered":1,"notes":1},
    "dir:meetings": {"covered":1,"notes":1},
    "dir:overview": {"covered":1,"notes":2},
    "dir:people": {"covered":6,"notes":6},
    "dir:technical": {"covered":2,"notes":2},
    "tag:architecture": {"covered":3,"notes":3},
    "tag:client": {"covered":3,"notes":3},
    "tag:decision-maker": {"covered":1,"notes":1},
    "tag:glossary": {"covered":1,"notes":1},
    "tag:integrations": {"covered":1,"notes":1},
    "tag:it": {"covered":1,"notes":1},
    "tag:kickoff": {"covered":1,"notes":1},
    "tag:medrecord": {"covered":1,"notes":1},
    "tag:organization": {"covered":2,"notes":2},
    "tag:overview": {"covered":0,"notes":1},
    "tag:platform": {"covered":1,"notes":1},
    "tag:requirements": {"covered":1,"notes":1},
    "tag:scope": {"covered":2,"notes":2},
    "tag:textflow": {"covered":1,"notes":1},
    "tag:timeline": {"covered":1,"notes":1},
    "tag:vendor": {"covered":3,"notes":3}
  },
  "kinds": {
    "component": 5,
    "decision": 1,
    "integration": 2,
    "meeting": 1,
    "organization": 2,
    "person": 4,
    "question": 5,
    "requirement": 12,
    "term": 7
  },
  "rels": {
    "about": 2,
    "attended": 3,
    "decided at": 1,
    "defined in": 3,
    "relies on": 2,
    "talks to": 6,
    "works for": 4
  },
  "skipped": 0,
  "views": {
    "glossary": {"form":"table","items":7,"kinds":["term"],"links":0,"rels":[]},
    "people": {"form":"columns","items":6,"kinds":["organization","person"],"links":4,"rels":["works for"]},
    "questions": {"form":"table","items":5,"kinds":["question"],"links":0,"rels":[]},
    "scope": {"form":"columns","items":14,"kinds":["integration","requirement"],"links":2,"rels":["relies on"]},
    "systems": {"form":"columns","items":7,"kinds":["component","integration"],"links":6,"rels":["talks to"]},
    "timeline": {"form":"timeline","items":2,"kinds":["decision","meeting"],"links":1,"rels":["decided at"]}
  }
}
```
