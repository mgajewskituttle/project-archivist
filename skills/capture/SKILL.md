---
name: capture
description: Quickly save knowledge stated in conversation (facts, context, insights, voice-note text) into the right place in a project knowledge base. Use when the user says "remember/note/save this" or shares project facts in chat.
argument-hint: "[--project slug] <knowledge to save>"
---

# Capture

Input: `$ARGUMENTS` (or the relevant part of the conversation if empty).

1. Choose the KB per the rules (*Which KB*). Facts about different projects → split them and file each in its own KB;
   unsure which project → ask. Read `INDEX.md`.
2. Split input into atomic facts. Translate to the KB's `base_language`.
3. For each fact, find the canonical note (`grep`, topic index). Update it; create a new note only if none fits.
4. Source = `conversation YYYY-MM-DD (user)`. Mark guesses/opinions as `> [!assumption]`. KB with an atlas: fill the
   front-matter fields `atlas/design.md` *Fields* asks for.
5. Contradiction with existing knowledge → keep both + row in `open-questions.md`; tell the user.
6. Unclear/missing info → row in `open-questions.md`.
7. Update directory `README.md` (new files), `INDEX.md` (new topics), `changelog.md`.

Reply: one line per fact — `fact → path` (prefix the slug in a workspace). No more.
