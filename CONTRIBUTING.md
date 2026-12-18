# Contributing to the project-archivist plugin

This repo is the **project-archivist Claude Code plugin**, not a knowledge base. Issues and pull requests are welcome.

## Layout

| Path | Role |
|---|---|
| `.claude-plugin/` | plugin + marketplace manifests |
| `rules/RULES.md` | generic KB rules injected into KB sessions |
| `skills/` | plugin skills, invoked as `/project-archivist:<name>` |
| `hooks/hooks.json`, `scripts/` | hooks and shell helpers |
| `template/` | skeleton copied by `/project-archivist:init`; `{{NAME}} {{SLUG}} {{DATE}} {{BASE_LANG}} {{INPUT_LANGS}} {{KB_VERSION}}` are filled by `scripts/init.sh` |
| `examples/` | worked example: `inputs/` and the KB `/project-archivist:ingest` made from them; `tests/run.sh` checks it stays clean |
| `docs/` | design documents (`design/`), README demo media (`media/`, under 3 MB) and the VHS tapes that record it, with their inputs (`demo-inputs/`) and the stand-in wiki MCP server (`demo-mcp/`); see `docs/recording.md` |
| `tests/run.sh` | dependency-free test runner |
| `.claude/CLAUDE.md` | loads this file as context when you develop the plugin with Claude Code |

## Rules for changes

- Generic behaviour goes in the plugin; nothing project-specific in `rules/`, `skills/` or `template/`.
- The directory layout lives in `template/INDEX.md` (*Directories*); `rules/RULES.md` doesn't repeat it. Keep the
  rules short (they are injected into every KB session; a test caps them at 700 words) and the paths they name in
  sync with `template/`.
- Skills call scripts as `"${CLAUDE_PLUGIN_ROOT}/scripts/…"` (Claude Code substitutes it in plugin skill text).
- When the template, rules or ingest behaviour change, update `examples/brightwater-booking-app/` to match.
- Scripts must stay silent (exit 0, no output) when no KB is present.
- User-visible change → bump `version` in `.claude-plugin/plugin.json` and add an entry to `CHANGELOG.md`. When a
  planned item ships, remove it from `ROADMAP.md`.

## Before opening a pull request

```bash
claude plugin validate .
bash tests/run.sh            # optional name filter: bash tests/run.sh secrets
```

Add a test to `tests/run.sh` for every script change. Requirements: `bash` (3.2+), `jq`, `perl`. CI runs the tests on
Ubuntu and macOS.
