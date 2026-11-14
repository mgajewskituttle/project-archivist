# Records docs/media/stop-hook.png and docs/media/lint.png. Run right after docs/demo.tape (it reuses the demo KB):
#   vhs docs/screens.tape  (see docs/recording.md)
Output docs/media/screens.gif
Require claude
Set Shell bash
Set FontSize 15
Set Width 1200
Set Height 760
Set Padding 16
Set Theme "Catppuccin Mocha"

Hide
Type 'source docs/demo-shell.sh && cd "$DEMO/projects/brightwater-booking-app"'
Enter
# Undo an earlier take, so the tape can be re-run.
Type "rm -f sources/whiteboard-photo-2.png* sources/*/whiteboard-photo-2.png*; sed -i.bak '/whiteboard-photo-2/d' sources/README.md && rm sources/README.md.bak; clear"
Enter
Sleep 1s
Type "claude --no-chrome --permission-mode acceptEdits --allowedTools Bash"
Enter
Wait+Screen@30s /accept edits on/
Sleep 1s
Show

# A file added without a sidecar or index row: the Stop hook blocks the end of the turn once.
Type "Copy the PNG filed under sources/ to sources/whiteboard-photo-2.png with cp. Do nothing else."
Sleep 600ms
Enter
Wait+Screen@3m /NO SIDECAR/
Sleep 2s
Screenshot docs/media/stop-hook.png
Hide
Sleep 90s
Show

Type "/project-archivist:lint"
Sleep 600ms
Enter
Hide
Wait+Screen@6m /Severity/
Sleep 8s
Show
Sleep 1s
Screenshot docs/media/lint.png
Sleep 2s

Hide
Ctrl+C
Ctrl+C
