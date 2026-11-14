# Records docs/media/demo.gif, the continuation of docs/init.tape: the example inputs dropped into inbox/, /project-archivist:ingest on the example inbox, then /project-archivist:ask.
# Run right after docs/init.tape, from the plugin repo root: vhs docs/demo.tape  (see docs/recording.md)
Output docs/media/demo.gif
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
Type 'source docs/demo-shell.sh && cd "$DEMO/projects/brightwater-booking-app" && clear'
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

Type "/project-archivist:ingest"
Sleep 600ms
Enter
Sleep 6s
Hide
Wait+Screen@8m /Filed as/
Sleep 4s
Show
Sleep 7s

Type "/project-archivist:ask When do we go live?"
Sleep 600ms
Enter
Sleep 3s
Hide
Wait+Screen@4m /teering/
Sleep 6s
Show
Sleep 8s

Hide
Ctrl+C
Ctrl+C
