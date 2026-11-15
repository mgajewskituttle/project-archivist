# Records docs/media/demo.gif: plain-language requests, no slash commands. The example inputs go into the inbox of a
# new, empty KB; asked to "file it", Claude picks the ingest skill. Then, in a new session (as a colleague would ask
# later), "When do we go live?" makes Claude pick the ask skill and answer from the KB, with sources and the conflict.
# Self-contained: the empty KB is made (hidden) with scripts/init.sh, at the path docs/init.tape uses, so the
# folder-trust dialog is already answered. A turn is over when the footer ends at "(shift+tab to cycle)": while Claude
# works it goes on with "· esc to interrupt". Run from the plugin repo root: vhs docs/demo.tape  (see docs/recording.md)
Output docs/media/demo.gif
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
Type 'source docs/demo-shell.sh && bash docs/demo-setup.sh >/dev/null && bash scripts/init.sh --name "Brightwater booking app" --dir "$DEMO/projects/brightwater-booking-app" --base-lang en --input-langs "pl, en" --git >/dev/null && cd "$DEMO/projects/brightwater-booking-app" && clear'
Enter
Sleep 3s
Show

Type "cp ../../inputs/* inbox/ && ls inbox/"
Enter
Sleep 2.5s

Hide
Type "claude --no-chrome --permission-mode acceptEdits --allowedTools Bash"
Enter
Wait+Screen@30s /accept edits on/
Sleep 1s
Show

# 1. Claude picks project-archivist:ingest by itself.
Type "I've dropped this week's project material into the inbox. Can you file it?"
Sleep 600ms
Enter
Hide
Wait+Screen@2m /Skill\(project-archivist:ingest\)/
Show
Sleep 4s
Hide
Sleep 3s
Wait+Screen@10m /cycle\)\s*$/
Sleep 2s
Show
Sleep 8s

# 2. Later, a new session: the question alone makes Claude pick project-archivist:ask.
Hide
Ctrl+C
Ctrl+C
Sleep 2s
Type "clear && claude --no-chrome --permission-mode acceptEdits --allowedTools Bash"
Enter
Wait+Screen@30s /accept edits on/
Sleep 1s
Show

Type "When do we go live?"
Sleep 600ms
Enter
Hide
Wait+Screen@2m /Skill\(project-archivist:ask\)/
Show
Sleep 4s
Hide
Sleep 3s
Wait+Screen@5m /cycle\)\s*$/
Sleep 2s
Show
Sleep 9s

Hide
Ctrl+C
Ctrl+C
