---
title: Requirements specification v0.3
type: source
original: ./2026-10-30-requirements-spec-v0-3.pdf
origin: sent by Claire Morgan (Brightwater) after the kickoff, action item from 2026-10-27
original_language: en
received: 2026-11-09
tags: [requirements, scope, integrations, timeline]
---

## Summary

Brightwater's requirements for the patient booking app, version 0.3, dated 30 October 2026, owned by Claire Morgan.
Eight functional requirements define the MVP: booking, rescheduling and cancelling, SMS reminders, passwordless
sign-in, a staff web panel, a three-tap booking flow and English/Polish UI; online payments are phase 2.
Four non-functional requirements cover availability, accessibility, EU data residency and peak load.
It puts the MedRecord EHR integration in MVP scope, which answers the open question from the kickoff, and repeats
the 1 March 2027 go-live for all 12 clinics.

## Key facts

- FR-1–FR-8: MVP functional requirements; FR-8 puts online payments out of scope (phase 2) — p. 1
- FR-4: sign-in by phone number + one-time SMS code, no passwords — p. 1
- FR-6: booking in at most 3 taps from the home screen — p. 1
- NFR-1 99.5 % monthly availability; NFR-2 WCAG 2.1 AA; NFR-3 EU Azure regions only; NFR-4 400 bookings/min peak — p. 2
- INT-1: MedRecord EHR, read and write appointments via HL7 FHIR R4, **in MVP scope**, confirmed by Brightwater IT on
  2026-10-29 — p. 2
- INT-2: TextFlow SMS gateway for reminders and sign-in codes — p. 2
- Go-live 1 March 2027, all 12 clinics at once — p. 2

## Used in

- [domain/requirements.md](../../domain/requirements.md)
- [technical/integrations.md](../../technical/integrations.md)
- [overview/project.md](../../overview/project.md)
- [open-questions.md](../../open-questions.md) — Q1, Q2
