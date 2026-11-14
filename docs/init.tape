# Records docs/media/init.gif: /project-archivist:init in an empty folder, then the structure it created.
# Run from the plugin repo root with the plugin installed: vhs docs/init.tape  (see docs/recording.md)
Output docs/media/init.gif
Require claude
Set Shell bash
Set FontSize 15
Set Width 1200
Set Height 760
Set Padding 16
Set Framerate 12
Set TypingSpeed 45ms
Set Theme "Catppuccin Mocha"

Hide
Type 'source docs/demo-shell.sh && bash docs/demo-setup.sh >/dev/null && cd "$DEMO/projects" && clear'
Enter
Sleep 2s
Show

Type "ls -A"
Enter
Sleep 1.5s

Hide
Type "claude --no-chrome --permission-mode acceptEdits --allowedTools Bash"
Enter
Wait+Screen@30s /accept edits on/
Sleep 1s
Show

Type '/project-archivist:init Brightwater booking app --base-lang en --input-langs "pl, en" --git'
Sleep 600ms
Enter
Sleep 4s
Hide
Wait+Screen@4m /project-archivist:ingest/
Sleep 3s
Show
Sleep 6s

Hide
Ctrl+C
Sleep 300ms
Ctrl+C
Sleep 1s
Type "clear"
Enter
Sleep 500ms
Show
Type "tree brightwater-booking-app"
Enter
Sleep 8s
