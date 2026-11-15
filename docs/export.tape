# Records docs/media/export.gif: plain-language requests, no slash commands. A steering-call transcript goes into
# inbox/; Claude picks the meeting skill to file it and write minutes, then the export skill to draft a client summary
# for the project wiki, and publishes it after an explicit "publish it". The wiki is docs/demo-mcp/demo-wiki.pl, a
# stand-in MCP server, started with --mcp-config. Starts from a copy of the worked example (docs/export-setup.sh), so it
# doesn't depend on the other tapes. A turn is over when the footer ends at "(shift+tab to cycle)": while Claude
# works it goes on with "· esc to interrupt". Run from the plugin repo root: vhs docs/export.tape  (see docs/recording.md)
Output docs/media/export.gif
Require claude
Set Shell bash
Set FontSize 15
Set Width 1200
Set Height 760
Set Padding 16
Set Framerate 12
Set TypingSpeed 40ms
Set Theme "Catppuccin Mocha"

Hide
Type 'source docs/demo-shell.sh && bash docs/export-setup.sh >/dev/null && cd "$DEMO/projects/brightwater-booking-app"'
Enter
Type 'export DEMO_WIKI_DIR="$DEMO/wiki"; alias demo-wiki="perl $DEMO/demo-wiki.pl"; clear'
Enter
Sleep 2s
Show

Type "cp ../../inputs/*.vtt inbox/ && ls inbox/"
Enter
Sleep 2.5s

Hide
Type 'claude --no-chrome --permission-mode acceptEdits --allowedTools Bash mcp__demo-wiki --mcp-config "$DEMO/demo-wiki.json" --strict-mcp-config'
Enter
Wait+Screen@30s /accept edits on/
Sleep 1s
Show

# 1. File the call: Claude picks project-archivist:meeting by itself.
Type "I've put the transcript of this morning's steering call in the inbox. Can you file it and write up the minutes?"
Sleep 600ms
Enter
Hide
Wait+Screen@2m /Skill\(project-archivist:meeting\)/
Show
Sleep 4s
Hide
Sleep 3s
Wait+Screen@10m /cycle\)\s*$/
Sleep 2s
Show
Sleep 8s

# 2. Client summary on the wiki: Claude picks project-archivist:export, drafts, and asks before publishing.
Type "Thanks. Can you put a summary of the call on the project wiki for the client?"
Sleep 600ms
Enter
Hide
Wait+Screen@2m /Skill\(project-archivist:export\)/
Show
Sleep 4s
Hide
Sleep 3s
Wait+Screen@10m /cycle\)\s*$/
Sleep 2s
Show
Sleep 9s

# 3. Approval → published through the demo-wiki MCP server; the KB records where.
Type "Looks good, publish it."
Sleep 600ms
Enter
Hide
Sleep 3s
Wait+Screen@5m /cycle\)\s*$/
Sleep 2s
Show
Sleep 6s

# The page as it now exists in the wiki.
Hide
Ctrl+C
Ctrl+C
Sleep 2s
Type "clear"
Enter
Show
Type "demo-wiki show | head -34"
Sleep 500ms
Enter
Sleep 8s
