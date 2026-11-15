---
title: React Native app on the client's Azure
type: decision
tags: [architecture, platform]
created: 2026-11-09
updated: 2026-11-15
sources: [../meetings/2026-10-27-kickoff.md, ../sources/notes/2026-10-27-kickoff-notes-pl.md]
status: confirmed
---

# 0001 — React Native app on the client's Azure

| Field | Value |
|---|---|
| Date | 2026-10-27 ([kickoff](../meetings/2026-10-27-kickoff.md)) |
| Decided by | Claire Morgan, Anna Kowalczyk, Piotr Zieliński (the kickoff attendees; the notes don't name who proposed it) |
| Source | [kickoff notes (Polish original)](../sources/notes/2026-10-27-kickoff-notes-pl.md), section *Ustalenia*, bullet 2 |
| Status | accepted |

## Context

The app must run on iOS and Android, and patient data must stay in the EU
([NFR-3](../domain/requirements.md#non-functional-requirements)).

## Decision

- One React Native codebase for iOS and Android.
- Backend hosted in Brightwater's existing Azure subscription, EU regions only.

## Options considered

Not recorded in the kickoff notes.

## Consequences

- Architecture follows Azure services (API Management in the [sketch](../technical/architecture.md)).
- Kodlab needs access to the client's Azure tenant — see [integrations](../technical/integrations.md#environments).
