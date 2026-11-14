# Recording the demo media

The README GIFs and screenshots in [`media/`](media/) are recorded with [VHS](https://github.com/charmbracelet/vhs),
which types into a real Claude Code session. Re-record them when the skills' output changes noticeably.

| File | What | Made by |
|---|---|---|
| `media/init.gif` | an empty folder, `/project-archivist:init`, then the tree of the new KB | [`init.tape`](init.tape) |
| `media/demo.gif` | continues in that KB: the [example inputs](../examples/inputs/) copied into `inbox/`, `/project-archivist:ingest`, then `/project-archivist:ask When do we go live?` | [`demo.tape`](demo.tape) |
| `media/stop-hook.png` | the Stop hook blocking a turn that left a file without a sidecar | [`screens.tape`](screens.tape) |
| `media/lint.png` | `/project-archivist:lint` reporting the duplicate that file created | [`screens.tape`](screens.tape) |

Keep `media/` under 2 MB in total: installing the plugin clones the whole repo.

## Steps

From the plugin repo root, with the plugin installed from a copy in `/tmp`, not from this checkout: Claude Code
prints the full path of every plugin script it runs, so a checkout under your home folder ends up in the media.

```bash
brew install vhs
```

```bash
rm -rf /tmp/project-archivist && mkdir /tmp/project-archivist && git archive HEAD | tar -x -C /tmp/project-archivist
```

```bash
claude plugin marketplace remove project-archivist; claude plugin marketplace add /tmp/project-archivist && claude plugin install project-archivist@project-archivist
```

The tapes run in this order and share one demo folder, `$TMPDIR/archivist-demo/`:

- `init.tape` runs [`demo-setup.sh`](demo-setup.sh), which recreates `projects/` (empty; the KB is created there) and
  `inputs/` (a copy of the example inputs). [`demo-shell.sh`](demo-shell.sh) sets a short prompt and a `tree`
  fallback when tree(1) isn't installed.
- `demo.tape` continues in `projects/brightwater-booking-app/`.
- `screens.tape` reuses the KB that `demo.tape` left behind.

**First time only:** Claude Code asks to trust each new folder, and the tapes don't answer that dialog. Run
`bash docs/demo-setup.sh`, then `claude` once in `$TMPDIR/archivist-demo/projects` and trust it; after recording
`init.tape`, do the same in `projects/brightwater-booking-app`. Trust is remembered per path.

```bash
vhs docs/init.tape
```

```bash
vhs docs/demo.tape
```

```bash
vhs docs/screens.tape && rm docs/media/screens.gif
```

The tapes hide the waiting (an ingest takes 1–2 minutes) and wait for text on screen
(`project-archivist:ingest`, `Filed as`, `teering`, `NO SIDECAR`, `Severity`); if a take fails with a timeout, the wording of the answer changed,
so adjust the pattern.

VHS writes large GIFs (`demo.gif` ~3.7 MB). Shrink both to 5 fps, 960 px, 24 colours (`demo.gif` ~1.5 MB, `init.gif`
~250 KB) and the screenshots to ~100 KB each:

```bash
for f in init demo; do ffmpeg -y -i docs/media/$f.gif -vf "fps=5,scale=960:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=24:stats_mode=diff[p];[b][p]paletteuse=dither=none:diff_mode=rectangle" /tmp/$f.gif && mv /tmp/$f.gif docs/media/$f.gif; done
```

```bash
for f in lint stop-hook; do ffmpeg -y -i docs/media/$f.png -vf "split[a][b];[a]palettegen=max_colors=48[p];[b][p]paletteuse=dither=none" /tmp/$f.png && mv /tmp/$f.png docs/media/$f.png; done
```

Check every frame before committing: answers vary by run, and the session header shows the model, plan and paths.
No frame may show a path under your home folder:

```bash
for f in init demo; do mkdir -p /tmp/frames-$f && ffmpeg -loglevel error -y -i docs/media/$f.gif -fps_mode passthrough /tmp/frames-$f/%04d.png; done
```

Then look through `/tmp/frames-*` (or OCR them) for `/Users/` or `/home/`.
