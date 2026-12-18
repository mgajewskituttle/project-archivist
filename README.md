# project-archivist — a project archive maintained by Claude

`project-archivist` is a [Claude Code](https://claude.com/claude-code) plugin that makes Claude the archivist of your
project: it **keeps** everything that reaches the project, **catalogs** it, and makes it **easy to find** months
later, down to who agreed what, when, and where it was said.

- **Keep.** Anything can go in: specs, emails, meeting notes, call transcripts, chat exports, whiteboard photos,
  spreadsheets, pasted text. The original is kept unchanged, so nothing is lost.
- **Catalog.** Each original gets a summary; its facts go into topic notes, meeting minutes, decision records and
  people cards, every fact linked to its source. Indexes and a map stay current; contradictions and gaps become open
  questions.
- **Find.** `/project-archivist:ask` answers from the archive only, with sources. It searches the notes first and
  the originals as a last resort, so a detail nobody wrote into the minutes can still be found in the transcript.
- **Export.** `/project-archivist:export` turns what is filed into documentation for others: minutes to send the
  client after a call, a Confluence page, a decision log, a status summary. You review the draft; on your approval
  it is published through MCP, and the archive records what was sent where.
- **See.** `/project-archivist:atlas` designs a visual atlas of the KB for this project (systems, scope, who's who,
  decisions over time…) and writes a script that rebuilds it from the notes, without Claude, locally or in CI. Later
  runs change the design only when the KB's shape calls for it.

**It works beside your tools, not instead of them.** If the project's documentation lives in Confluence and its tasks
in Jira, they stay there; connect them through MCP if you like. The archive is the full record behind them: the
place to look when you know something was agreed but not when, or by whom.

**1. Create a knowledge base.** In an empty folder, `/project-archivist:init` creates the KB: a folder per topic,
each with an index, plus `kb.yaml`, the `INDEX.md` map, an `inbox/` and a git repo.

![/project-archivist:init in an empty folder, then the tree of the new knowledge base](https://raw.githubusercontent.com/mgajewskituttle/project-archivist/main/docs/media/init.gif)

**2. Feed it and ask, in plain words.** Continuing in that KB: five messy files go into `inbox/` (Polish meeting notes,
a PDF spec, a whiteboard photo, an email that contradicts the spec, an unreadable audio file). Asked to "file it",
Claude picks the ingest skill: each file is filed with a summary and its facts go into notes. Later, in a new
session, "When do we go live?" makes it pick the ask skill, which answers from the KB alone, citing files and flagging
the conflicting go-live dates. Waits are cut.

![Plain requests: "Can you file it?" makes Claude pick the ingest skill for five inputs; in a new session "When do we go live?" makes it pick the ask skill, which answers with sources and the open conflict](https://raw.githubusercontent.com/mgajewskituttle/project-archivist/main/docs/media/demo.gif)

**3. Just ask, and export.** No slash commands this time, only plain requests. The transcript of a steering call goes
into `inbox/`. Asked to "file it and write up the minutes", Claude picks the meeting skill: the transcript is
archived and minutes and decision records are written, each anchored to a timestamp. Asked to "put a summary on the
project wiki for the client", it picks the export skill, drafts a client version and asks first. On "publish it" the
page goes to the wiki over MCP, and the KB records where and when. The wiki here is a small
[stand-in MCP server](docs/demo-mcp/demo-wiki.pl); in a real project it would be Confluence or another wiki
connected through its own MCP server. Waits are cut.

![Plain requests: Claude files a steering-call transcript with the meeting skill, drafts client minutes with the export skill, and publishes them to a wiki over MCP after approval](https://raw.githubusercontent.com/mgajewskituttle/project-archivist/main/docs/media/export.gif)

**You don't need the slash commands.** Every skill has a description Claude matches against what you ask: "add this
to the KB", "what did we agree about X?", "send the client the minutes" all work. The commands are there for when you
want to be explicit.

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

## Who agreed what, and when

Every decision record and set of minutes says who agreed, the date, and the source with an anchor: a page, a
section, a timestamp in a transcript, the sender and date of an email. So questions like these get a traceable
answer:

```
/project-archivist:ask Who agreed to host the backend on the client's Azure, and when?
/project-archivist:ask When did the go-live date change, and who proposed it?
```

When a topic changed over time, the answer is a dated timeline. When only an original mentions it (a remark in a call
transcript that never made it into the minutes), the answer says so and offers to add it to the notes.

## Export to your tools

The archive is for the team; clients and stakeholders read documentation in the tools they already use. Connect
those tools through MCP (e.g. an Atlassian MCP server for Confluence, a mail server for email drafts) and list them in
the KB's `INDEX.md` *External sources* with a direction: `import`, `export` or `both`.

In plain words or as commands:

```
> I've put the transcript of today's steering call in the inbox, can you write up the minutes?
> Put a summary of the call on the project wiki for the client.
> Give me an internal decision log as a file, don't publish anything.

/project-archivist:meeting inbox/2026-11-13-steering.vtt      # file the transcript, write minutes and decisions
/project-archivist:export minutes 2026-11-13 --to confluence  # client minutes: draft → your approval → published
/project-archivist:export decision-log --audience internal    # a file in exports/, nothing published
```

- **Draft first.** Every export is saved in `exports/` and shown to you; nothing is published or sent without your
  explicit approval. Email destinations get a draft, not a sent message.
- **Audience filter.** Client exports leave out assumptions, `> [!internal]` content, internal action items and
  personal details, and turn unresolved conflicts into "to be confirmed".
- **The KB remembers what was sent.** Each export records its sources, destination and date, so
  `/project-archivist:ask Did we tell the client about X?` has an answer, and `/project-archivist:lint` flags
  published pages whose notes changed since.
- **Pull back in.** `/project-archivist:ingest --from confluence <page>` files a page, email or ticket from a connected
  tool like any other input, with its link as the origin.
- `export_language` in `kb.yaml` sets the default language of exports, e.g. notes in English, client minutes in
  Polish.

## Personal data

A KB holds information about real people (`people/`, meetings, emails). You are responsible for it: under the GDPR
and similar laws you (or your organization) are the controller; the plugin only files what you give it. In practice:

- **Transcripts and recordings hold the most.** Record calls only with the participants' consent, and file only
  what you may keep.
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
| `/project-archivist:ingest [path]` | process `inbox/` (or a file / pasted text, any format) into the KB |
| `/project-archivist:meeting [material]` | file one meeting's material (notes, transcript, recording, chat) and write minutes, decisions, action items |
| `/project-archivist:capture <text>` | save facts from the conversation |
| `/project-archivist:ask [--all] <question>` | answer from the KB only, with sources; notes first, originals as a last resort; who agreed what, when |
| `/project-archivist:export <kind> <scope> [--to <tool>]` | minutes, pages, decision log or status for people outside the KB: draft, approve, publish via MCP |
| `/project-archivist:atlas [design\|review\|build\|publish]` | a visual atlas of the KB, rebuilt from the notes by a script (CI-ready); redesigned only when the KB's shape calls for it |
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
| `kb.yaml` | name, slug, base language, input languages, export language |
| `INDEX.md` | the map: directories, topics, key docs, project skills, MCP sources |
| `CLAUDE.md` | project-specific rules |
| `overview/`, `domain/`, `technical/`, `people/` | the knowledge, as topic notes |
| `meetings/`, `decisions/` | minutes and decision records: what, who, when, source |
| `sources/` | the archive: every original as it arrived, any format, each with a summary (sidecar) |
| `exports/` | drafts and records of what was sent out: audience, sources, destination, date |
| `inbox/` | drops waiting for `/project-archivist:ingest` |
| `open-questions.md`, `changelog.md` | running logs |

Requirements: `bash`, `jq`, `perl`, `git` (optional).

Tests: `bash tests/run.sh` (same requirements, no test framework needed); CI runs them on Ubuntu and macOS.

See [ROADMAP.md](ROADMAP.md) for planned skills, [CHANGELOG.md](CHANGELOG.md) for changes and
[CONTRIBUTING.md](CONTRIBUTING.md) to help.

## License

[MIT](LICENSE) © 2026 Mateusz Gajewski-Tuttle
