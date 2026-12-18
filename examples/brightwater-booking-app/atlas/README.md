# atlas

A visual, browsable view of this KB: systems, scope, people, meetings and decisions, open questions, glossary. It is a
**compiled view**: it holds no facts of its own. To change what it shows, fix the note and rebuild; never edit
`dist/`.

| File | What |
|---|---|
| [design.md](design.md) | the design: views, what each reads and why, the baseline for reviews |
| `build.sh` | `bash atlas/build.sh [--audience internal\|client] [--out DIR]` → `dist/index.html` + `dist/atlas.json` |
| `extract.pl` | KB → `atlas.json`, written for this KB's notes |
| `atlas-lib.pl` | helpers `extract.pl` uses (copied from the project-archivist plugin) |
| `template.html` | the page; `build.sh` embeds the data |
| `dist/` | build output, not committed |

Rebuild after changing notes: `bash atlas/build.sh`. Needs `bash` and `perl` only, so CI can run it. Redesign with
`/project-archivist:atlas`, which proposes structural changes only when the KB's shape calls for them.
