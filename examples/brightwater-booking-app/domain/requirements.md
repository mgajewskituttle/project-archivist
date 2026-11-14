---
title: Requirements
type: note
tags: [requirements, scope]
created: 2026-11-09
updated: 2026-11-09
sources: [../sources/specs/2026-10-30-requirements-spec-v0-3.pdf]
status: draft
---

# Requirements

Canonical list, from [spec v0.3](../sources/specs/2026-10-30-requirements-spec-v0-3.pdf.md) (2026-10-30).
Status is `draft` until the spec reaches v1.0.

## Functional requirements (MVP)

| ID | Requirement | Source |
|---|---|---|
| FR-1 | Book by clinic, specialty, doctor and time slot | spec p. 1 |
| FR-2 | Reschedule or cancel up to 2 h before the appointment | spec p. 1 |
| FR-3 | SMS reminder 24 h before, via [TextFlow](../technical/integrations.md#textflow-sms) | spec p. 1 |
| FR-4 | Sign-in with phone number + one-time SMS code; no passwords | spec p. 1 |
| FR-5 | Web panel for clinic staff to manage bookings | spec p. 1 |
| FR-6 | Booking in at most 3 taps from the home screen | spec p. 1 |
| FR-7 | English and Polish UI | spec p. 1 |
| FR-8 | Online payments — out of MVP (phase 2) | spec p. 1; also [kickoff](../meetings/2026-10-27-kickoff.md) |

## Non-functional requirements

| ID | Requirement | Source |
|---|---|---|
| NFR-1 | Availability 99.5 % monthly, excluding planned maintenance | spec p. 2 |
| NFR-2 | Accessibility: WCAG 2.1 AA | spec p. 2 |
| NFR-3 | Patient data only in EU Azure regions | spec p. 2 |
| NFR-4 | Peak load 400 bookings/min (Monday mornings) | spec p. 2 |

## Integrations

INT-1 (MedRecord EHR) and INT-2 (TextFlow SMS) → [technical/integrations.md](../technical/integrations.md).
