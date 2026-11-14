---
title: Integrations and environments
type: note
tags: [integrations, medrecord, textflow]
created: 2026-11-09
updated: 2026-11-09
sources: [../sources/specs/2026-10-30-requirements-spec-v0-3.pdf, ../sources/email/2026-11-04-medrecord-freeze-go-live.eml]
status: draft
---

# Integrations and environments

## MedRecord EHR

| Field | Value | Source |
|---|---|---|
| Purpose | read and write appointments | [spec](../sources/specs/2026-10-30-requirements-spec-v0-3.pdf.md) INT-1, p. 2 |
| Protocol | HL7 FHIR R4 | spec INT-1, p. 2 |
| In MVP | yes — confirmed by Brightwater IT on 2026-10-29 | spec INT-1, p. 2 |
| Constraint | vendor freeze on new integrations until 2027-01-31 | [email 2026-11-04](../sources/email/2026-11-04-medrecord-freeze-go-live.eml.md) |
| Contact | [Tom Reyes](../people/tom-reyes.md) | email |

The freeze is why Brightwater IT proposes moving go-live — see [open-questions.md](../open-questions.md) Q2.

## TextFlow SMS

| Field | Value | Source |
|---|---|---|
| Purpose | appointment reminders (FR-3) and sign-in codes (FR-4) | spec INT-2, p. 2 |

## Environments

- Test-environment access: Brightwater IT service desk, queue `EXT-VENDORS`; credentials are issued per person
  ([email](../sources/email/2026-11-04-medrecord-freeze-go-live.eml.md)). No credentials are stored in this KB.
