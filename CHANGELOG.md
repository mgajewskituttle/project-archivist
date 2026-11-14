# Changelog

User-visible changes to the project-archivist plugin (named `kb` before 0.2.0), newest first. Versions follow `version` in `.claude-plugin/plugin.json`.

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
