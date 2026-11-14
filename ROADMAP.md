# Roadmap

Planned skills and features. A skill is implemented as `skills/<name>/SKILL.md`; then move its row to *Done*.

## Skills

| Skill | Invocation | Purpose |
|---|---|---|
| `migrate` | `/project-archivist:migrate [path]` | Turn an existing folder of project notes (or a KB made by copying `template/` by hand) into a plugin KB: add `kb.yaml`, build `INDEX.md` and directory indexes, keep project skills in `.claude/skills/` |
| `meeting` | `/project-archivist:meeting [notes/transcript]` | Meeting note `meetings/YYYY-MM-DD-topic.md`; extract decisions, action items, open questions, new people |
| `decision` | `/project-archivist:decision` | Decision record in `decisions/NNNN-title.md`: context, options, rationale, consequences |
| `brief` | `/project-archivist:brief [topic]` | Project or topic status summary (onboarding, pre-meeting prep) |
| `person` | `/project-archivist:person <name>` | Create/update person or organization card in `people/` |
| `mcp-import` | `/project-archivist:mcp-import <source> [query]` | Pull selected material from MCP (Drive, Gmail, Calendar…) and process like `/project-archivist:ingest`, with `origin` = system + ID |
| `projects` | `/project-archivist:projects` | List the KBs in a workspace with status (inbox size, open questions, last change) |

## Features

| Feature | Notes |
|---|---|
| Template upgrades | `kb.yaml` `kb:` schema version + a migration step when the template structure changes |
| Configurable sections | enable/disable or add top-level directories per KB in `kb.yaml` |

## Done

Shipped items are listed in [CHANGELOG.md](CHANGELOG.md).
