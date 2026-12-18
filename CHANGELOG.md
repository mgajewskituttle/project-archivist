# Changelog

User-visible changes to the project-archivist plugin (named `kb` before 0.2.0), newest first. Versions follow `version` in `.claude-plugin/plugin.json`.

## 0.5.0

- New `/project-archivist:atlas [design|review|build|publish]`: designs a visual, browsable atlas of a KB tailored
  to the project (views in four forms: linked columns, table, timeline, cards; a detail panel for every item, with
  its links and its source note) and writes `atlas/` into the KB: `design.md`, a project-specific `extract.pl`, a
  `template.html`, and `build.sh` + `atlas-lib.pl` copied from the plugin. `bash atlas/build.sh [--audience
  internal|client]` rebuilds one self-contained `atlas/dist/index.html` from the notes with bash and perl only (no
  Claude, no network), so CI can run it; the same KB gives the same bytes. Items the design expects but the notes
  don't support are reported as skipped, never drawn half-way. Later runs review the design against a recorded
  baseline of the KB's shape (`scripts/atlas-review.pl`) and propose changes only on fixed structural triggers.
  The page looks like a survey sheet: items are map symbols on graph paper, one colour and shape per kind, with a
  legend and a side drawer. The design step sets its palette and fonts to suit the project (`design.md` *Look*).
  Publishing runs the secrets check first and goes to a Claude artifact or a connected tool, after approval.
- `ask` uses a built atlas to find items and their relations; `lint` reports items the atlas build skips; `ingest`,
  `capture` and `meeting` fill the front-matter fields an atlas design asks for.
- The index check treats `atlas/` code as generated: no sidecars for it, `atlas/dist/` skipped.
- Rules: `atlas/` is a generated view; never edit `atlas/dist/`, fix the note.
- `atlas-lib.pl` keeps the KB conventions it relies on (skipped directories, status and tags fields, what each
  audience hides, callout kinds, date fields) in one table; an `extract.pl` can override them with `conventions(...)`.
- Example KB: an atlas with six views and its design record.

## 0.4.1

- README demo 2 (`docs/media/demo.gif`) re-recorded with plain-language requests, no slash commands: "Can you file
  it?" makes Claude pick the ingest skill, and "When do we go live?" in a new session makes it pick the ask skill. The
  tape no longer needs `init.tape` to run first (it makes the empty KB itself) and waits for Claude Code's idle footer.

## 0.4.0

- New `/project-archivist:export <minutes|page|decision-log|status> <scope> [--to <tool>]`: drafts documentation for
  people outside the KB (client call minutes, Confluence-style pages, a decision log, a status summary), filters it
  for the audience (`client` leaves out assumptions, `> [!internal]` content and personal details), saves it in
  `exports/` and, only after explicit approval, publishes it through a connected MCP server (email: a draft only).
  Each export records `sources`, `exported_to` and `exported_on`.
- New `/project-archivist:meeting`: one meeting's material in any form (notes, transcript, recording, chat log,
  email recap) → originals filed, minutes with anchors, decision records (superseding earlier ones), action items,
  open points; then offers an export.
- `/project-archivist:ingest --from <source> <item>` pulls a page, email, file or ticket from a connected tool and
  files it like any other input; pages this KB exported are compared with the export instead of re-imported.
- `/project-archivist:ask` also searches `exports/` and answers "did we tell the client X?".
- `/project-archivist:lint` checks decisions for who/when/source, meetings without minutes, and exports: published
  pages whose notes changed since, old drafts, missing destinations.
- Template: `exports/` folder, `export_language` in `kb.yaml`, a *Direction* column (`import`, `export`, `both`) in
  `INDEX.md` *External sources*. Rules: `> [!internal]` callout, `type: export`, writes to tools only via export.
  Existing KBs need no migration: the first `/project-archivist:export` creates `exports/` and adds the column.
- Example KB: a draft client export of the kickoff minutes.
- The project one-pager's *My role* row is now *Our side (who keeps this KB)*, so export and ask know who "we" and
  "the client" are (a live run read "did we tell the client…" the wrong way round without it).
- Lint reports decisions with *Decided by* `not recorded` as one `low` row, not one `med` row each.
- README demo 3 (`docs/media/export.gif`): plain-language requests, no slash commands. Claude files a steering-call
  transcript with the meeting skill, drafts client minutes with the export skill, and publishes them on approval to
  a wiki over MCP. The wiki is a stand-in MCP server in core Perl (`docs/demo-mcp/demo-wiki.pl`, with a test); the
  tape and its setup are `docs/export.tape` and `docs/export-setup.sh`. The README also says the slash commands are
  optional. The cap on `docs/media/` goes from 2 MB to 3 MB to fit the third GIF (644 KB).
- The meeting skill carries the filing steps itself instead of pointing to the ingest skill's file, which Claude
  Code asked permission to read (found while recording).
- Roadmap: `meeting`, `export` and `mcp-import` (now `ingest --from`) shipped; `brief` folded into `export status`.

## 0.3.0

- The plugin is now framed as a project **archivist**: keep everything, catalog it, find it later. It works beside the
  project's own tools (wiki, tracker, email). README, rules and plugin descriptions say so.
- Every input's original is kept unchanged under `sources/`, in any format, including pasted text (saved as `.md` with
  `origin: pasted in conversation`). Meeting material of any kind (notes, transcript, recording, chat log) stays in
  `sources/`, and minutes go to `meetings/`.
- `/project-archivist:ingest` reads transcripts, subtitles and chat exports with speakers and timestamps. It
  transcribes audio and video only when a transcription tool is already installed, and otherwise files them unread.
- New rule 12, *Who, when, where*: decisions and commitments record who agreed, the date, and the source with an
  anchor (page, section, timestamp, sender + date). Decision records start with a *Date / Decided by / Source /
  Status* table, and minutes anchor each decision and action item.
- `/project-archivist:ask` searches in tiers: notes → decisions and minutes → sidecars → the originals as a last
  resort. It answers "who agreed what, when" with an anchor or a dated timeline, and says when something appears only
  in an original.
- Example KB updated: decision 0001 and the kickoff minutes cite the Polish original by section.

## 0.2.2

- Published at <https://github.com/mgajewskituttle/project-archivist> under the MIT license (`LICENSE`); install
  with `claude plugin marketplace add mgajewskituttle/project-archivist`.
- `plugin.json` has `author`, `homepage`, `repository` and `license`; the marketplace names its owner.
- README images load from `raw.githubusercontent.com`, so they also show outside GitHub.
- Demo media re-recorded with the plugin loaded from `/tmp`, so no local paths show; `docs/recording.md` says how.

## 0.2.1

- `/project-archivist:ingest` writes a `decisions/NNNN-title.md` record for each decision a source records as agreed
  (found missing in a live smoke test, where the kickoff's agreed stack stayed a bullet in the meeting note).
- README demo: two GIFs (`/project-archivist:init` in an empty folder; then an ingest and an ask in that KB), and screenshots of the Stop hook and `/project-archivist:lint`, recorded
  from a live session with VHS tapes in `docs/` (see `docs/recording.md` to re-record).
- `examples/README.md` shows a real `/project-archivist:ask` answer instead of an illustrative one.

## 0.2.0

- Renamed from `kb` to `project-archivist`: commands are now `/project-archivist:init`, `/project-archivist:ingest`,
  `/project-archivist:capture`, `/project-archivist:ask` and `/project-archivist:lint`; the marketplace is also
  `project-archivist`, so the plugin installs as `project-archivist@project-archivist`. Existing KBs: change
  `kb@kb-kit` to `project-archivist@project-archivist` in `.claude/settings.json`. The KB format (`kb.yaml`, folders)
  is unchanged.

## 0.1.6

- Personal data: new rule 11 (person notes hold work facts only), `/kb:ingest` leaves private and sensitive details
  in the original, `people/README.md` says what to record, and a README section covers responsibility, private
  repos and erasure (including git history).

## 0.1.5

- `/kb:ingest` detects a file that is already in the KB (byte-identical copy under `sources/`, or several copies in
  `inbox/`) and doesn't file it twice; `/kb:lint` reports identical originals. New script `scripts/find-duplicates.sh`
  (SHA-256 of the files in `inbox/` and `sources/`).
- `CONTRIBUTING.md` and this changelog. Plugin-development context moved from the root `CLAUDE.md` (which plugin
  installs don't load and the validator warns about) to `.claude/CLAUDE.md`.

## 0.1.4

- Session-start rules cut from ~940 to ~590 words (no Skills/Structure tables; the layout lives in `INDEX.md`).
- Skills call scripts via `${CLAUDE_PLUGIN_ROOT}`.

## 0.1.3

- Worked example in `examples/` (inbox before, KB after one `/kb:ingest`), checked by the tests.
- `.kb-ignore` marker hides a folder's KBs from workspace discovery.

## 0.1.2

- Tests (`tests/run.sh`, no dependencies) and CI on Ubuntu and macOS.
- `/kb:ingest` handles unreadable formats with stub sidecars and an open question.
- `/kb:lint` secret scan (`find-secrets.pl`) matches value-shaped secrets and masks them.

## 0.1.1

- Stop hook blocks only on issues new since the session started.
- Exact index matching; an ancestor folder's `README.md` may list a file.
- Link check handles `<…>`, `%20` and titles.
- Quoted, validated `kb.yaml` values.

## 0.1.0

- `init`, `ingest`, `capture`, `ask` (`--all`), `lint`; plugin packaging; multi-KB workspaces.
