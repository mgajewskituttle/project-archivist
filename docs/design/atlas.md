# Design: `/project-archivist:atlas`

Status: **implemented** in plugin 0.5.0 ([skills/atlas/SKILL.md](../../skills/atlas/SKILL.md)). See *As built* at the end
for where the implementation differs from this proposal.

## Summary

The atlas is a visual, browsable view of one KB: processes, people, systems, business rules, KPIs, decisions,
drawn as graphs, flows and tables where they help, with a detail panel for every item. Example: a KPI view with
three columns (*sources → KPIs → viewers*); hovering a KPI highlights its sources and viewers, clicking opens its
definition, data sources and owners.

`/project-archivist:atlas` **designs** an atlas tailored to the project and writes **everything needed to rebuild it
without Claude**: an `atlas/` folder in the KB with a build script and a page template. Anyone can then rebuild it
from the current KB locally, in CI or anywhere else. Run again later, the skill **reviews** the design and proposes
structural changes only when the KB's shape has changed enough to need them.

## Roles

| Layer | Where | Who changes it |
|---|---|---|
| Knowledge (canonical) | the KB's notes, as today | ingest, capture, meeting, people |
| Design (project-specific) | `atlas/design.md`, `atlas/template.html`, `atlas/extract.pl` | the atlas skill, reviewed by a person |
| Build (deterministic) | `atlas/build.sh` → `atlas/dist/` | nobody; it just runs |

The atlas is a **compiled view, never a second source of truth**: it holds no facts of its own, and nobody edits the
HTML. Facts are fixed in the notes; the next build shows them.

Claude's judgement is spent where it pays off, once per design, not on every build. Builds are fast, free, offline,
and give the same page for the same KB, so the page doesn't rearrange itself between visits and diffs stay readable.

## Layout in a KB

```
atlas/
  README.md        directory index (rule 3): what the atlas is, how to build and publish it
  design.md        the design record: views, what each covers, why, and the baseline (below)
  build.sh         entry point: bash atlas/build.sh [--audience internal|client] [--out DIR]
  extract.pl       KB → atlas.json: which notes are which kind of item, and how they relate
  template.html    the project's page: layout, views, components (vanilla JS, inline SVG, no CDN)
  dist/            build output, not committed (atlas/.gitignore)
    index.html     one self-contained file: template + embedded atlas.json
    atlas.json     the item graph, also read by Claude (see *Claude reads the atlas*)
```

`atlas/` is not in `template/`: it appears when the skill first runs, which also adds its row to `INDEX.md`
(*Directories*, *Key documents*).

### Build

`build.sh` → `extract.pl` reads the KB (front matter, headings, tables, relative links) and writes `atlas.json`;
`build.sh` then injects it into `template.html`. Requirements match the plugin's own scripts: `bash`, `perl`, `jq`.
No Node, no network, no Claude. The output is one HTML file that opens from disk, deploys to any static host and
publishes as a Claude artifact as is.

The extraction is the part most likely to differ per project, so it is generated, not shared: `extract.pl` is written
for this KB's actual structure (e.g. the FR/NFR tables in `domain/requirements.md`, the people cards, a KPI table
in a topic note). The plugin ships a small library (`scripts/atlas-lib.pl`: front matter, tables, links, anchors,
escaping) that the generated script uses, so the project-specific part stays short and readable.

### `atlas.json`

```json
{
  "kb": "brightwater", "built": "2026-12-17", "audience": "internal",
  "kinds": { "kpi": { "label": "KPIs", "view": "kpi-flow" } },
  "items": [
    { "id": "kpi/conversion-rate", "kind": "kpi", "title": "Conversion rate",
      "summary": "…", "note": "domain/kpis.md#conversion-rate", "status": "confirmed",
      "fields": { "definition": "…", "refresh": "daily" } }
  ],
  "links": [ { "from": "source/crm", "to": "kpi/conversion-rate", "rel": "feeds" } ]
}
```

Every item points back to its note and anchor, so the page can show "source: `domain/kpis.md`" and Claude can go
from an atlas item to the canonical text.

## Where the structure comes from

Relations the atlas draws (KPI ← source, KPI → viewer) must exist in the KB, or the build has nothing to draw.
In order of preference:

1. **Existing structure:** links, tables with ID columns, headings, `type:` and `tags:` in front matter. Most of it is
   there already.
2. **Optional front-matter fields** that the design asks for, when a relation has no other home, e.g.
   `feeds: [../technical/crm.md]`, `viewers: [../people/claire-morgan.md]`. They are ordinary relative links (rule 6:
   no copies), checked by `lint` like any other link.
3. Never a separate data file in `atlas/`: that would be a second source of truth.

The design states which notes and fields each view reads. When it needs fields that notes don't have yet, the skill
lists the notes and proposes the edits (or leaves them to ingest), and `extract.pl` reports items it had to skip
(a KPI with no source) instead of drawing a broken graph. The ingest, capture and meeting skills learn to fill those
fields once a KB has an atlas design that asks for them (`atlas/design.md` *Fields*).

## The skill

```
/project-archivist:atlas [--project slug] [design | build | publish] [--audience internal|client] [--to <target>]
```

With no mode: **design** if the KB has no `atlas/`, otherwise **review**.

### Design (no atlas yet)

1. Read `INDEX.md`, `kb.yaml`, `CLAUDE.md`, `overview/project.md`, then survey the KB: kinds of things it records,
   how many of each, how they relate.
2. Propose the atlas in one message: the views (e.g. *Process flows*, *KPI map*, *Who's who*, *Systems and
   integrations*, *Decision timeline*, *Glossary*), what each shows and why that form suits this project, and any
   front-matter fields it needs. A view earns its place only if the KB has enough material for it; a project with
   three people gets a table, not a graph.
3. On approval, write `atlas/` (as in *Layout*), run `build.sh`, open or report the result, add the `INDEX.md` rows
   and a `changelog.md` entry.

### Review (atlas exists): no redesign without cause

The design record holds a **baseline**: per kind, how many items and links the design was made for, and the views
that show them. Review compares the KB's current **structure** with it, not its content: new facts are the build's
job, not a reason to redesign.

A structural change is proposed only when at least one of these holds:

| Trigger | Example |
|---|---|
| A kind of item has no view | 9 notes now describe integrations; nothing shows them |
| A view outgrew its form | the KPI flow went from 12 to 70 nodes and is no longer readable |
| A view is empty or nearly so | the decision timeline shows one item |
| Relations exist that no view shows | KPIs now link to teams, the map ignores it |
| The build reports many skipped items | 15 processes skipped for missing `owner:` |
| The user asks for a change | "add a view of the release process" |

Thresholds live in the skill text, so review is predictable and testable. If none holds: say *"the design still
fits"*, rebuild, change nothing else. If some hold: list each proposed change with its trigger, apply only the
approved ones, update the baseline and the design record's *Changes* section.

### Build and publish

- `build`: runs `atlas/build.sh` (the same command CI runs), reports skipped items.
- `publish`: builds, runs `find-secrets.pl` on the output and stops on findings, then publishes:
  - **Claude artifact**: when the session has an artifacts connector. A publish creates the artifact on the first
    run and records its id in `atlas/design.md` (*Published*), so later runs update the same one.
  - **Other targets** (`--to`): a row in `INDEX.md` *External sources* with direction `export`, as for
    `/project-archivist:export`.
  - **Self-hosted**: not this skill's job; CI runs `build.sh` and deploys `dist/` (see *CI*).

### Audience

`--audience client` (anyone outside the team) leaves out `> [!internal]` callouts, notes tagged internal, and
`status: draft` items unless the design says otherwise; `internal` (default) shows everything except `outdated`,
marking drafts and `> [!assumption]` content as such. "Our side" and "the client" come from `overview/project.md`,
as for export.

## CI

The plugin documents a workflow but doesn't ship one: the KB's repo is the user's. Example for GitHub Actions:

```yaml
on: { push: { branches: [main], paths-ignore: ['atlas/dist/**'] } }
jobs:
  atlas:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - run: bash atlas/build.sh --audience internal
      - uses: actions/upload-pages-artifact@v3
        with: { path: atlas/dist }
```

CI never runs Claude, so it needs no API key and can't change the design. Publishing to a Claude artifact needs a
Claude session and stays in the skill.

A git commit hook was considered and rejected: it would slow every commit, and running Claude there would cost
tokens and change the page on every commit. An optional Stop-hook nudge ("atlas design reviewed N changes ago")
is possible later; it would only remind, never build.

## Claude reads the atlas

- `atlas.json` is the KB's item graph. `/project-archivist:ask` can use it to find items and their relations quickly,
  then read the canonical note it points to; the answer cites the note as today.
- Every item has a stable anchor (`index.html#kpi/conversion-rate`). When the KB's atlas has a published URL
  (`atlas/design.md` *Published*), answers can link to the exact place: *"see the KPI map: <url>#kpi/conversion-rate"*.
- Item ids derive from note paths and headings, so they survive rebuilds; renames are handled like other moves.

## Safety

- `build.sh` and `extract.pl` are code that Claude wrote and CI runs: the first design and every structural change
  go through the user's review (a pull request where the KB is in git).
- All KB text is HTML-escaped by `atlas-lib.pl`; the template never `eval`s data or loads remote scripts.
- Personal data follows rule 11: the atlas shows what person notes hold and nothing more.
- Publishing always runs the secrets check first (rule 9).

## Plugin changes

| Path | Change |
|---|---|
| `skills/atlas/SKILL.md` | new skill: design, review, build, publish |
| `scripts/atlas-lib.pl` | shared helpers for generated `extract.pl`: front matter, tables, links, anchors, escaping |
| `rules/RULES.md` | one line: `atlas/` is a generated view; never edit `dist/`, fix the note instead (within the 700-word cap) |
| `skills/ingest`, `capture`, `meeting` | fill the fields `atlas/design.md` asks for, when present |
| `skills/ask` | use `atlas.json` and link to the published atlas when present |
| `skills/lint` | report items the atlas build skips |
| `examples/brightwater-booking-app/atlas/` | a generated atlas for the worked example |
| `tests/run.sh` | `build.sh` runs cleanly on the example; output is self-contained (no remote URLs) and escaped; a second build is byte-identical; review on an unchanged KB proposes no change (checked via the baseline logic in a script, not the model) |
| `docs/` | CI workflow example; a demo recording of the atlas |
| `plugin.json`, `CHANGELOG.md`, `ROADMAP.md` | version bump, entry, roadmap row moved |

## Open questions

1. **Shared view components.** Should the plugin ship optional building blocks (flow graph, timeline, people grid)
   that `template.html` can copy in, or should every template be written from scratch? Shipping them gives more
   consistent quality; from scratch gives more freedom. Proposed: ship a few as reference, Claude may adapt or ignore.
2. **Multi-KB workspaces.** One atlas per KB only, or also a workspace-level index page linking each KB's atlas?
3. **Review trigger in CI.** Should CI also run the structural check (no Claude, just the baseline comparison) and
   open an issue when a redesign looks warranted?

## As built (0.5.0)

Where the implementation differs from the proposal above:

- **Shared files are copied into the KB.** `atlas/build.sh` and `atlas/atlas-lib.pl` are copies of
  `scripts/atlas-build.sh` and `scripts/atlas-lib.pl`, so CI builds without the plugin installed. Review refreshes
  them when the plugin's copies change.
- **`as_of`, not `built`.** `atlas.json` carries the newest `updated:` date of the notes it read instead of the build
  date, so the same KB gives byte-identical output.
- **Views are a list in `atlas.json`** (`id, label, form, kinds, rels, about`) rather than a `view` per kind: one kind
  can appear in several views (integrations in *Systems* and *Scope* in the example).
- **The baseline is a fenced `json atlas-baseline` block** in `design.md`, written and compared by
  `scripts/atlas-review.pl`; triggers and thresholds are in that script's header.
- **Open question 1:** answered as proposed: `scripts/atlas-template.html` ships four forms (columns, table, timeline,
  cards) that a design adapts. Questions 2 and 3 stay open.
- **Conventions are configurable.** `atlas-lib.pl` keeps the KB conventions it relies on (skipped directories and
  files, sidecar directories, status and tags fields, the statuses and tags hidden per audience, callout kinds,
  date fields) in one table with project-archivist defaults; `conventions(...)` overrides them, so the build engine
  also works on Markdown collections that aren't archivist KBs.
- Not done yet: a demo recording of the atlas.
