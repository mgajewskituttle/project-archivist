# Recording the demo media

The README GIFs and screenshots in [`media/`](media/) are recorded with [VHS](https://github.com/charmbracelet/vhs),
which types into a real Claude Code session. Re-record them when the skills' output changes noticeably.

| File | What | Made by |
|---|---|---|
| `media/init.gif` | an empty folder, `/project-archivist:init`, then the tree of the new KB | [`init.tape`](init.tape) |
| `media/demo.gif` | plain requests, no slash commands: the [example inputs](../examples/inputs/) copied into `inbox/` of an empty KB, "Can you file it?" (ingest skill), then in a new session "When do we go live?" (ask skill) | [`demo.tape`](demo.tape) |
| `media/export.gif` | plain requests, no slash commands: a steering-call transcript filed as minutes (meeting skill), a client summary drafted and, after "publish it", put on a wiki over MCP (export skill) | [`export.tape`](export.tape) |
| `media/stop-hook.png` | the Stop hook blocking a turn that left a file without a sidecar | [`screens.tape`](screens.tape) |
| `media/lint.png` | `/project-archivist:lint` reporting the duplicate that file created | [`screens.tape`](screens.tape) |

Keep `media/` under 3 MB in total (a test checks it): installing the plugin clones the whole repo.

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
- `demo.tape` starts over: it reruns `demo-setup.sh` and makes an empty KB at `projects/brightwater-booking-app/` with
  `scripts/init.sh` (hidden), so it can be recorded on its own. Like `export.tape`, it uses plain-language prompts and
  waits until the footer ends at `(shift+tab to cycle)`. The question is asked in a new session: in the same session
  Claude answers from what it has just filed, without the ask skill.
- `screens.tape` reuses the KB that `demo.tape` left behind.
- `export.tape` starts over: [`export-setup.sh`](export-setup.sh) replaces `projects/brightwater-booking-app/` with a
  copy of the [worked example](../examples/brightwater-booking-app/), adds the stand-in wiki to its `INDEX.md`
  *External sources*, and puts the steering-call transcript from [`demo-inputs/`](demo-inputs/) in `inputs/`. The
  wiki is [`demo-mcp/demo-wiki.pl`](demo-mcp/demo-wiki.pl), an MCP server in core Perl that keeps pages as Markdown
  files in `wiki/`; Claude starts it from `--mcp-config` (`--strict-mcp-config` keeps your own MCP servers out of the
  recording). The prompts are plain language on purpose, to show that Claude picks the skills itself. Between turns
  the tape waits until the footer ends at `(shift+tab to cycle)`; while Claude works it goes on with `· esc to interrupt`.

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

```bash
vhs docs/export.tape
```

The tapes hide the waiting (an ingest takes 1–2 minutes). `demo.tape` and `export.tape` wait for the skill Claude
picks (`Skill(project-archivist:…)`) and then for the idle footer; `init.tape` and `screens.tape` wait for text in the
answer (`NO SIDECAR`, `Severity`…). If a take fails with a timeout, Claude picked another skill or the wording
changed: look at the last screen in the VHS output and adjust the prompt or the pattern.

VHS writes large GIFs (`demo.gif` ~3.7 MB). Shrink the GIFs to 5 fps, 960 px, 24 colours (`demo.gif` ~1.5 MB, `init.gif`
~250 KB) and the screenshots to ~100 KB each:

```bash
for f in init demo export; do ffmpeg -y -i docs/media/$f.gif -vf "fps=5,scale=960:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=24:stats_mode=diff[p];[b][p]paletteuse=dither=none:diff_mode=rectangle" /tmp/$f.gif && mv /tmp/$f.gif docs/media/$f.gif; done
```

```bash
for f in lint stop-hook; do ffmpeg -y -i docs/media/$f.png -vf "split[a][b];[a]palettegen=max_colors=48[p];[b][p]paletteuse=dither=none" /tmp/$f.png && mv /tmp/$f.png docs/media/$f.png; done
```

Check every frame before committing: answers vary by run, and the session header shows the model, plan and paths.
No frame may show a path under your home folder:

```bash
for f in init demo export; do mkdir -p /tmp/frames-$f && ffmpeg -loglevel error -y -i docs/media/$f.gif -fps_mode passthrough /tmp/frames-$f/%04d.png; done
```

Then look through `/tmp/frames-*` (or OCR them) for `/Users/` or `/home/`.
