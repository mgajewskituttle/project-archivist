---
name: atlas
description: Design a visual, browsable atlas of a project knowledge base (process flows, systems and integrations, KPI maps, who's who, decision timeline, glossary…) tailored to the project, and write the scripts that rebuild it from the notes without Claude, locally or in CI; later runs review the design and propose structural changes only when the KB's shape calls for them. Also builds and publishes it. Use when the user wants a map, overview page, diagram or dashboard of the whole KB, or asks to build, update or publish the atlas.
argument-hint: "[--project slug] [design | review | build | publish] [--audience internal|client] [--to <source>]"
---

# Atlas

Input: `$ARGUMENTS`. The atlas is a **compiled view** of one KB: it holds no facts of its own, nobody edits its HTML,
and a fact is fixed in its note, never in the atlas. Claude's judgement goes into the design, once; builds are plain
scripts, the same for the same KB.

Choose the KB per the rules (*Which KB*); read `INDEX.md`, `kb.yaml`, `CLAUDE.md`, `overview/project.md`.
Mode: as given; otherwise **design** if the KB has no `atlas/design.md`, else **review**.

## What lives in `atlas/`

| File | Origin |
|---|---|
| `README.md` | written: what the atlas is, how to build it; lists every file here (rule 3) |
| `design.md` | written: the design record (below), with the baseline |
| `extract.pl` | written for this KB: notes → `atlas.json` |
| `template.html` | copied from `${CLAUDE_PLUGIN_ROOT}/scripts/atlas-template.html`, its *LOOK* block set for the project |
| `build.sh` | copied unchanged from `${CLAUDE_PLUGIN_ROOT}/scripts/atlas-build.sh` |
| `atlas-lib.pl` | copied unchanged from `${CLAUDE_PLUGIN_ROOT}/scripts/atlas-lib.pl`: the build must run without the plugin |
| `.gitignore` | `dist/` |
| `dist/` | build output: `index.html` (one self-contained file) and `atlas.json` |

A worked example: `${CLAUDE_PLUGIN_ROOT}/examples/brightwater-booking-app/atlas/`. Read its `extract.pl` and
`design.md` before writing your own.

## Design (no atlas yet)

1. **Survey** the KB's shape, not its prose: the kinds of things it records (requirements, processes, systems,
   KPIs, people, decisions, meetings, terms…), how many of each, where they live (a table, a `##` section per item,
   a note per item), and how they relate (links, ID columns, *Field/Value* rows, front matter).
2. **Propose** the atlas in one message and wait for approval. Per view: name, form, the kinds it shows, the
   relations it draws, which notes and columns it reads, and why this form suits this project. Forms the template
   has: `columns` (kinds side by side, links drawn between them, hover shows neighbours), `table`, `timeline`
   (items with a `date`), `cards`. A view earns its place only if the KB has material for it: at least 3 items, and
   for `columns` at least a few links; a project with three people gets a table, not a graph. Say which relations
   have no home in the notes and propose front-matter fields for them (`feeds: [../technical/crm.md]`): relative
   links, never a data file in `atlas/` (that would be a second source of truth). List the notes that would need
   them; edit them only if the user agrees. Propose the **look** too (see *Look* below) in two or three lines.
3. **Write** `atlas/` as in the table. `extract.pl`:
   - `require "$FindBin::Bin/atlas-lib.pl"` and use its helpers (`kb_notes`, `read_note`, `tables`, `table_rows`,
     `kv_table`, `section`, `cell_links`, `item_for_path`, `new_atlas`, `add_item`, `add_link`, `skip`,
     `write_atlas`); the header of `atlas-lib.pl` documents them. Its defaults follow this plugin's conventions
     (skipped directories, `status`, `tags`, callouts); call `conventions()` only for a KB that departs from them.
   - Declare every kind and view in `new_atlas`; views list the relations they draw in `rels`.
   - Ids from file names, table ID columns or headings (`person/claire-morgan`, `requirement/fr-3`), never from
     counters, so links and URLs survive rebuilds.
   - Every item points to its note and anchor. Fields hold work facts only (rule 11): no private contacts.
   - Something the design expects but the notes don't support (a KPI with no source) → `skip()` with the reason,
     never a guess and never a broken drawing.
   - Respect `--audience` with `visible()`; `add_item` already strips callouts for `client`. State any exception
     in `design.md` *Audience*.
   - Keep the template's rules: no remote scripts, styles, fonts or images; KB text only via `textContent`.
   - In `template.html` change the *LOOK* block (and kind `color`s in `new_atlas`) as approved; leave the layout
     and script alone unless a view truly needs it.
4. **Build**: `bash atlas/build.sh`. Fix `extract.pl` until it runs cleanly; skipped items that reflect real gaps
   stay, and you report them. Then record the baseline:
   `perl "${CLAUDE_PLUGIN_ROOT}/scripts/atlas-review.pl" baseline "<KB path>" --write`.
5. **Index and log**: `INDEX.md` *Directories* row for `atlas/` and *Key documents* row for `atlas/design.md`;
   `changelog.md` row.

`design.md` (`type: note`, `tags: [atlas]`) sections: intro (what the KB looks like now) · *Views* (table: view,
form, kinds, relations drawn, reads, why) · *Fields* (front-matter fields the design asks notes for, or "none") ·
*Look* (palette, fonts, kind colours, and why) · *Audience* · *Published* (artifact or URL, or "not published") ·
*Changes* (date, change, trigger) · *Baseline* (written by the script). A later request to restyle changes only the
*LOOK* block and *Look*, with a *Changes* row; it is not a redesign.

### Look

The template is a survey sheet: a sidebar with the views, a filter and a legend; items drawn as map symbols on
graph paper, one colour and shape per kind; links as routes; the selected item in a side drawer. Its *LOOK* block
holds every token a project may change: paper, sheet, ink, muted, grid, focus and draft colours, the kind palette
(`--kinds`, in kind order; a kind's `color` in `new_atlas` overrides it) and two font stacks (UI and prose).

- Take the look from the project's own world, not from a house style: a hospital booking app and a mining
  logistics KB should not look alike. Use the client's brand colours when the notes record them; otherwise pick a
  palette that fits the domain. Keep ink on paper at 7:1 contrast or more, and give dark mode its own values.
- Fonts must be installed ones (no web fonts): name a stack per platform, as the template does.
- Avoid the defaults that make generated pages look alike: warm cream paper with a terracotta accent, near-black
  with one neon accent, all-caps labels, shadowed rounded cards, gradients, text joined with middle dots.
- Kind colours carry meaning: related kinds may share a hue family; a kind the reader must notice (open
  questions, risks) gets the strongest one.
- Check the result: open `dist/index.html` in a browser, light and dark, at desktop and phone width, before you
  call the design done.

## Review (atlas exists): no redesign without cause

1. Refresh the shared files: if `atlas-lib.pl` or `build.sh` differ from the plugin's copies, copy them over and
   say so. Don't touch `extract.pl` or `template.html` for this.
2. `bash atlas/build.sh` (internal audience: the baseline is made from it), then
   `perl "${CLAUDE_PLUGIN_ROOT}/scripts/atlas-review.pl" check "<KB path>"`. It compares the KB's **structure** with
   the baseline and prints one line per trigger (`NO VIEW`, `OUTGREW`, `EMPTY`, `UNSHOWN RELATION`, `SKIPPED`);
   thresholds are in the script's header. New facts are the build's job, never a reason to redesign.
3. **No triggers** and no request from the user → reply *"The design still fits"*, with the build's counts and
   skipped items. Change nothing else.
4. **Triggers**, or the user asked for a change → propose one change per trigger (or per request): what changes in
   which view, and why. Apply only the approved ones, rebuild, re-record the baseline (`baseline --write`), add a row
   to *Changes* with its trigger, update `README.md` if files changed, log in `changelog.md`. An unapproved trigger
   stays in the next review's output; that is fine.

`extract.pl` and `template.html` are code that CI runs: where the KB is in git, suggest a branch and pull request
for the first design and for every structural change.

## Build

`bash atlas/build.sh [--audience internal|client] [--out DIR]`: the same command CI runs. Report the counts it prints
and each `- SKIPPED:` line, with the note to fix. Missing `atlas/` → offer design.

## Publish

1. Build for the audience asked (`client` unless the user says `internal`, as for export; who "we" and "the client"
   are comes from `overview/project.md`).
2. `perl "${CLAUDE_PLUGIN_ROOT}/scripts/find-secrets.pl" "<KB path>/atlas/dist"` → any hit: stop and report it
   (masked). Fix the note, not the output.
3. Say what will be published, where, and for which audience; publish **only after explicit approval**.
4. Destination:
   - **Claude artifact** (default, when an artifacts connector is connected): publish `dist/index.html` as is. The
     first time, create it and record its id and link in `design.md` *Published*; later, publish a new version of
     the same artifact. Artifacts start private: tell the user they decide who sees it.
   - **`--to <source>`**: a row in `INDEX.md` *External sources* with direction `export` or `both`, through its MCP
     server, as `/project-archivist:export` does; record the location in *Published*.
   - **Self-hosted**: not this skill's job. Point to the CI example below.
5. Log in `changelog.md`: audience, destination.

## CI

The plugin ships no workflow; the KB's repository is the user's. When asked, add one like this (GitHub Pages):

```yaml
on: { push: { branches: [main] } }
permissions: { contents: read, pages: write, id-token: write }
jobs:
  atlas:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - run: bash atlas/build.sh --audience internal
      - uses: actions/upload-pages-artifact@v3
        with: { path: atlas/dist }
      - uses: actions/deploy-pages@v4
```

CI never runs Claude: it needs no API key and can't change the design. Use `--audience client` for anything outside
the team, and remember a Pages site may be public.

Reply: one short table — mode, views (or the triggers), items / links / skipped, where the output is.
