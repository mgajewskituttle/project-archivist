---
name: ask
description: Answer a question about a project strictly from its knowledge base, citing file paths; with --all, across every KB in the workspace. Use when the user asks what is known about a project, a person, a system, a decision, etc.
argument-hint: "[--project slug | --all] <question>"
---

# Ask

Question: `$ARGUMENTS`

1. **Scope:** `--all` → every KB in the session; otherwise one KB, chosen per the rules (*Which KB*).
2. Per KB in scope: read `INDEX.md` (topic index, directory `README.md`s).
3. Search content: `grep -ri` with terms in the KB's `base_language` + synonyms from `overview/glossary.md`
   (translate the question's terms if it is in another language).
4. Read the matching notes; follow their links to sources when precision matters.
5. Answer **only** from the KB(s):
   - Short. Tables for enumerable facts. With `--all`, add a *Project* column.
   - Cite paths for every claim: `(domain/x.md)`; with `--all`: `(slug: domain/x.md)`.
   - Flag `status: draft|outdated` notes and `[!assumption]` content as such.
   - Conflicting sources → show both.
6. Not found → say `Not in the knowledge base.` and offer to add the question to that KB's `open-questions.md`.
   General knowledge may be added only if clearly labeled as *not from the KB*.

Answer in the language of the question.
