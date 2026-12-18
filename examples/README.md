# Example: one `/project-archivist:ingest` run

A worked example of what the plugin does with a messy inbox. The project is made up: **Brightwater Clinics**, a
chain of 12 clinics, is having a patient booking app built by **Kodlab**, a software vendor. Every person, company,
system and address here is fictional.

| Folder | What |
|---|---|
| [`inputs/`](inputs/) | **before:** five files as they arrived, the way a real project inbox looks |
| [`brightwater-booking-app/`](brightwater-booking-app/) | **after:** the knowledge base once `/project-archivist:init` and `/project-archivist:ingest` have processed them |

The KB was made with the plugin's `scripts/init.sh`, the inputs were copied into its `inbox/`, and Claude processed
them by following [`skills/ingest/SKILL.md`](../skills/ingest/SKILL.md). The result was then committed. It passes
`check-index.sh --full` and `find-secrets.pl`, and `bash tests/run.sh` keeps it that way.

## Inputs → where they went

| Input | Kind | Filed as | Knowledge extracted into |
|---|---|---|---|
| `kickoff-notes-pl.md` | meeting notes, **Polish** | [`sources/notes/…-kickoff-notes-pl.md`](brightwater-booking-app/sources/notes/2026-10-27-kickoff-notes-pl.md) (original, untouched) | [English meeting note](brightwater-booking-app/meetings/2026-10-27-kickoff.md), [decision 0001](brightwater-booking-app/decisions/0001-react-native-on-client-azure.md), [people cards](brightwater-booking-app/people/README.md), [glossary](brightwater-booking-app/overview/glossary.md) |
| `requirements-v0.3.pdf` | 2-page PDF | [`sources/specs/…-requirements-spec-v0-3.pdf`](brightwater-booking-app/sources/specs/2026-10-30-requirements-spec-v0-3.pdf) + [sidecar](brightwater-booking-app/sources/specs/2026-10-30-requirements-spec-v0-3.pdf.md) | [requirements](brightwater-booking-app/domain/requirements.md), [integrations](brightwater-booking-app/technical/integrations.md), [one-pager](brightwater-booking-app/overview/project.md) |
| `whiteboard-architecture.png` | photo of a sketch | [`sources/diagrams/…-architecture-whiteboard.png`](brightwater-booking-app/sources/diagrams/2026-11-03-architecture-whiteboard.png) + [sidecar](brightwater-booking-app/sources/diagrams/2026-11-03-architecture-whiteboard.png.md) | [architecture](brightwater-booking-app/technical/architecture.md) |
| `email-go-live.eml` | email | [`sources/email/…-medrecord-freeze-go-live.eml`](brightwater-booking-app/sources/email/2026-11-04-medrecord-freeze-go-live.eml) + [sidecar](brightwater-booking-app/sources/email/2026-11-04-medrecord-freeze-go-live.eml.md) | [integrations](brightwater-booking-app/technical/integrations.md), a **conflict** in [open questions](brightwater-booking-app/open-questions.md) |
| `call-recording.m4a` | audio (a 28-byte stand-in) | [`sources/recordings/call-recording.m4a`](brightwater-booking-app/sources/recordings/call-recording.m4a) + [stub sidecar](brightwater-booking-app/sources/recordings/call-recording.m4a.md) | nothing; it was not guessed. An open question asks for a transcript |

`inbox/` ends up empty; every new file is listed in its folder's `README.md` and [`INDEX.md`](brightwater-booking-app/INDEX.md).

## What to look at

**1. A conflict is recorded, not overwritten.** The kickoff and the spec say go-live is 1 March 2027. A later email
proposes 15 April. The KB keeps both, with sources, in
[`open-questions.md`](brightwater-booking-app/open-questions.md):

| # | Question | Context / source | Status |
|---|---|---|---|
| Q2 | **Conflict:** go-live 1 March 2027 or 15 April 2027? | 1 March: kickoff, spec p. 2. 15 April: proposed by Brightwater IT because of the MedRecord freeze until 2027-01-31 (email), not signed off. Both kept; decision at the steering meeting 2026-11-18 | open |

**2. A later source answers an earlier question.** The kickoff left open whether the MedRecord integration is in
the MVP (Q1). The spec answers it, so Q1 is marked `answered`, with the page number.

**3. Every artifact gets a sidecar.** For example, the
[PDF's sidecar](brightwater-booking-app/sources/specs/2026-10-30-requirements-spec-v0-3.pdf.md) has a summary, key
facts with page numbers, and the notes that use it.

**4. Unreadable files are not guessed.** The audio file gets a stub sidecar (`Not read: audio file…`) and Q3 asks
for a transcript.

**5. Translation keeps the original.** The Polish notes stay in `sources/notes/` unchanged. The English meeting note
quotes the original wording where it matters, for example the committed date.

**6. Guesses are labelled.** The sketch draws only one arrow into the database. The
[architecture note](brightwater-booking-app/technical/architecture.md) marks its reading as `> [!assumption]` and
raises Q5.

**7. Credentials are not stored.** The email explains how to request test-environment access. The KB records *where*
to ask (`EXT-VENDORS` queue) and no credentials.

**8. An export for the client, filtered.** [`exports/2026-11-15-minutes-kickoff.md`](brightwater-booking-app/exports/2026-11-15-minutes-kickoff.md)
is what `/project-archivist:export minutes 2026-10-27` drafts from the kickoff minutes: plain prose without KB links,
no assumptions or internal technical questions (Q4, Q5), the go-live conflict as "to be confirmed". It is a draft
(`status: draft`, no destination connected); once published, `exported_to` and `exported_on` record where and when.

**9. An atlas of the KB.** [`atlas/`](brightwater-booking-app/atlas/README.md) is what `/project-archivist:atlas`
made for this KB: six views (systems, scope, who's who, meetings and decisions, open questions, glossary), chosen in
[`design.md`](brightwater-booking-app/atlas/design.md) for a KB this small. `bash atlas/build.sh` rebuilds
`atlas/dist/index.html` from the notes with no Claude involved; `--audience client` leaves out open questions and
internal content.

### Asking the KB

Run in `brightwater-booking-app/`, `/project-archivist:ask When do we go live?` answers only from the KB, with sources.
A real answer (plugin 0.2.0, Claude Code 2.1.308; wording varies by run):

> **The go-live date is not settled. Two dates conflict.**
>
> | Date | Source | Status |
> |---|---|---|
> | **1 March 2027** (all 12 clinics at once) | kickoff (`meetings/2026-10-27-kickoff.md`), requirements spec v0.3, p. 2 (`sources/specs/2026-10-30-requirements-spec-v0-3.pdf.md`) | Current plan |
> | **15 April 2027** | Proposed by Brightwater IT (Tom Reyes) in an email of 2026-11-04 (`sources/email/2026-11-04-medrecord-freeze-go-live.eml.md`) | Proposal only, not signed off |
>
> - **Why the move is proposed:** MedRecord has a vendor freeze on new integrations until 2027-01-31. Moving to 15 April would leave six weeks of integration testing (`technical/integrations.md`).
> - **Who decides:** Claire Morgan, Product Owner, approves the go-live date (`people/claire-morgan.md`).
> - **When it gets decided:** at the steering meeting on **2026-11-18** (`open-questions.md`, Q2, status open).
>
> Until then, `overview/project.md` records 1 March 2027 as the date, marked as challenged.

The [demo GIF](../docs/media/demo.gif) shows the same question on a KB made live from these inputs.

## Try it yourself

```bash
claude plugin install project-archivist@project-archivist          # if not installed yet
```

Then, in a scratch folder:

```
/project-archivist:init Brightwater booking app --base-lang en --input-langs "pl, en"
```

Copy `examples/inputs/*` into the new KB's `inbox/`, open Claude Code in that folder and run `/project-archivist:ingest`. Your
result will differ in wording and file names, but it should match the example in structure. A live run on
2026-11-14 (plugin 0.2.1) did: sidecars for the PDF, PNG and email, a stub sidecar for the audio file, the Polish
original kept next to an English meeting note, the go-live conflict kept with both sources, and decision records for
what the kickoff agreed. It found one more thing than this example: the email's "six weeks" of testing doesn't match
31 January → 15 April.

## Why `examples/` has a `.kb-ignore`

Opening Claude Code in a folder makes the plugin look for KBs up to three levels down. The empty
[`.kb-ignore`](.kb-ignore) file stops this KB being picked up when you work on the plugin itself. To explore the
example as a KB, open Claude Code inside `brightwater-booking-app/`. You can use the same marker for archived KBs in
your own workspace.
