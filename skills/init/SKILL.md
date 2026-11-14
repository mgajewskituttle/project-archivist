---
name: init
description: Create a new project knowledge base from the kb template — folder, kb.yaml, structure, indexes. Use when the user wants to start a new project KB or set up knowledge management for a project.
argument-hint: "<project name> [--dir path] [--slug slug] [--base-lang en] [--input-langs \"pl, en\"] [--git]"
---

# Init

Input: `$ARGUMENTS`.

1. **Gather** (ask only for what's missing, in one question):
   - project name (required);
   - target folder — default `./<slug>` next to the other KBs in a workspace;
   - base language (default `en`) and input languages;
   - `git init`? (default yes — one repo per project keeps client data separate).
2. **Run** the scaffolder:

   ```bash
   bash "${CLAUDE_PLUGIN_ROOT}/scripts/init.sh" --name "<name>" --dir "<dir>" --base-lang <code> --input-langs "<codes>" [--git]
   ```

   It refuses a non-empty target or a target inside another KB — report that, don't work around it.
3. **Fill** `overview/project.md` with whatever the user already said about the project (source:
   `conversation YYYY-MM-DD (user)`). Leave unknown fields empty.
4. **Tell the user** (short):
   - path and slug of the new KB;
   - to open a Claude Code session in that folder (or its workspace); the KB's `.claude/settings.json` enables the
     `project-archivist` plugin there;
   - next step: drop material into `inbox/` and run `/project-archivist:ingest`.
