# project-archivist — project knowledge bases maintained by Claude

`project-archivist` is a [Claude Code](https://claude.com/claude-code) plugin that turns Claude into the archivist of
your project knowledge: it files documents, writes summaries for every artifact, keeps a map and indexes current,
tracks open questions and contradictions, and answers questions only from what is filed — with sources.

**1. Create a knowledge base.** In an empty folder, `/project-archivist:init` creates the KB: a folder per topic,
each with an index, plus `kb.yaml`, the `INDEX.md` map, an `inbox/` and a git repo.

![/project-archivist:init in an empty folder, then the tree of the new knowledge base](https://raw.githubusercontent.com/mgajewskituttle/project-archivist/main/docs/media/init.gif)

**2. Feed it and ask.** Continuing in that KB: five messy files go into `inbox/` (Polish meeting notes, a PDF spec, a
whiteboard photo, an email that contradicts the spec, an unreadable audio file). `/project-archivist:ingest` files
each one with a summary and extracts the facts into notes. `/project-archivist:ask` then answers from the KB alone,
citing files and flagging the conflicting go-live dates. Waits are cut.

![/project-archivist:ingest files five inputs, then /project-archivist:ask answers "When do we go live?" with sources and the open conflict](https://raw.githubusercontent.com/mgajewskituttle/project-archivist/main/docs/media/demo.gif)

Each project gets its **own knowledge base (KB)**: a plain folder of Markdown, ideally its own git repo. The plugin
holds the engine (skills, rules, integrity hook), so every KB stays pure data and gets fixes when you update the plugin.

See [`examples/`](examples/) for a worked example: five messy inputs (Polish meeting notes, a PDF spec, a
whiteboard photo, an email that contradicts the spec, an audio file) and the knowledge base one `/project-archivist:ingest` made
from them.

## Install

```bash
claude plugin marketplace add mgajewskituttle/project-archivist
claude plugin install project-archivist@project-archivist
```

## Create a knowledge base

In any Claude Code session:

```
/project-archivist:init Acme CRM rollout --base-lang en --input-langs "pl, en"
```

This creates `./acme-crm-rollout/` from [`template/`](template/). Open Claude Code in that folder — its
`.claude/settings.json` enables the plugin there.

## Many projects at once

Keep each KB in its own folder (and repo). To work across them, put them under one parent folder and open Claude Code
there:

```
work/                      ← workspace: open Claude Code here
├── acme-crm-rollout/      ← KB (kb.yaml) — own git repo
└── beta-portal/           ← KB (kb.yaml) — own git repo
```

- The plugin finds KBs by their `kb.yaml`: the KB containing the session folder, or every KB up to 3 levels below it.
  An empty `.kb-ignore` file in a folder hides the KBs under it (e.g. archived projects); opening a session inside one
  still works.
- Every skill targets one KB: the one you're in, the one the file belongs to, or `--project <slug>`; if unclear, Claude asks.
- `/project-archivist:ask --all <question>` searches across all KBs; nothing is copied between them.
- The integrity hook checks each KB separately.
- To enable the plugin for the whole workspace, add `"enabledPlugins": {"project-archivist@project-archivist": true}` to `work/.claude/settings.json`.

## Personal data

A KB holds information about real people (`people/`, meetings, emails). You are responsible for it: under the GDPR
and similar laws you (or your organization) are the controller; the plugin only files what you give it. In practice:

- **Keep it minimal.** Person notes record work facts only: role, organization, responsibilities, work contact, and
  the source of each. The rules tell Claude not to copy private details (private phone or address, health, opinions
  about a person) from emails or signatures into notes.
- **Originals stay unchanged.** Files in `sources/` keep everything they contained, signatures included. Don't file
  material you aren't allowed to keep.
- **Keep KB repos private.** Content is sent to the model like anything else in a Claude Code session; follow your
  organization's rules for which data may be used with Claude.
- **Erasure takes more than deleting the note.** Remove the person's note, their mentions and any originals you may
  not keep, then clean the git history (e.g. `git filter-repo`) and any clones.

This is a guide, not legal advice.

## Skills

| Skill | Use |
|---|---|
| `/project-archivist:init <name>` | create a new KB |
| `/project-archivist:ingest [path]` | process `inbox/` (or a file / pasted text) into the KB |
| `/project-archivist:capture <text>` | save facts from the conversation |
| `/project-archivist:ask [--all] <question>` | answer from the KB only, with file citations |
| `/project-archivist:lint [fix]` | integrity audit: indexes, sidecars, links, frontmatter, secrets… |

Project-specific skills go in the KB's own `.claude/skills/` and are listed in its `INDEX.md`.

## How it works

| Piece | What |
|---|---|
| [`rules/RULES.md`](rules/RULES.md) | the archivist rules, injected at session start when a KB is present |
| [`hooks/hooks.json`](hooks/hooks.json) | `SessionStart` (inject KB list + rules) and `Stop` (block finishing while files are unindexed or lack a sidecar — only for issues that appeared during the session; pre-existing ones are left to `/project-archivist:lint`). Both are silent outside a KB. |
| [`scripts/`](scripts/) | `init.sh` scaffolder, `check-index.sh` integrity check, `check-links.pl` link check, `find-secrets.pl` secret scan, `find-duplicates.sh` duplicate-file check, `lib.sh` KB discovery |
| [`skills/`](skills/) | the plugin skills |
| [`template/`](template/) | the skeleton of a new KB |
| [`examples/`](examples/) | a worked example: inputs and the KB made from them |

The Stop hook in action: a file was added without a sidecar, so Claude can't end the turn until it writes one.

![Stop hook blocking the end of a turn: NO SIDECAR for sources/whiteboard-photo-2.png](https://raw.githubusercontent.com/mgajewskituttle/project-archivist/main/docs/media/stop-hook.png)

`/project-archivist:lint` later reports that the same file is a byte-identical copy and asks which one to keep:

![Lint report: which duplicate copy to keep, a Polish original without a header, the other checks passed](https://raw.githubusercontent.com/mgajewskituttle/project-archivist/main/docs/media/lint.png)

A KB contains:

| Path | Contents |
|---|---|
| `kb.yaml` | name, slug, base language, input languages |
| `INDEX.md` | the map: directories, topics, key docs, project skills, MCP sources |
| `CLAUDE.md` | project-specific rules |
| `overview/`, `domain/`, `technical/`, `people/`, `meetings/`, `decisions/`, `sources/` | the knowledge |
| `inbox/` | drops waiting for `/project-archivist:ingest` |
| `open-questions.md`, `changelog.md` | running logs |

Requirements: `bash`, `jq`, `perl`, `git` (optional).

Tests: `bash tests/run.sh` (same requirements, no test framework needed); CI runs them on Ubuntu and macOS.

See [ROADMAP.md](ROADMAP.md) for planned skills, [CHANGELOG.md](CHANGELOG.md) for changes and
[CONTRIBUTING.md](CONTRIBUTING.md) to help.

## License

[MIT](LICENSE) © 2026 Mateusz Gajewski-Tuttle
