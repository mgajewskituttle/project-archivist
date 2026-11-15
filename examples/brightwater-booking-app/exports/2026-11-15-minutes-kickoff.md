---
title: Kickoff minutes for Brightwater Clinics
type: export
kind: minutes
audience: client
language: en
tags: [kickoff, minutes]
created: 2026-11-15
updated: 2026-11-15
sources: [../meetings/2026-10-27-kickoff.md, ../decisions/0001-react-native-on-client-azure.md, ../domain/requirements.md, ../open-questions.md]
status: draft
exported_to: ""
exported_on: ""
---

# Kickoff — booking app — 27 October 2026

Teams call, 60 minutes. Attendees: Claire Morgan (Product Owner, Brightwater Clinics), Anna Kowalczyk (PM, Kodlab),
Piotr Zieliński (tech lead, Kodlab).

## Purpose

Start the patient booking app for Brightwater's 12 clinics, which is to replace most phone bookings.

## Decisions

| Decision | Agreed by |
|---|---|
| Go-live on 1 March 2027, all clinics at once | all attendees |
| One React Native app for iOS and Android; backend in Brightwater's existing Azure subscription | all attendees |
| Patient data stays in EU regions | all attendees |

MVP scope: booking, rescheduling and cancelling appointments, and SMS reminders 24 hours before. Online payments
follow in phase 2.

## Action items

| Who | What | Due | Status |
|---|---|---|---|
| Claire Morgan | send the requirements specification | 31 Oct | done (v0.3 received 30 Oct) |
| Piotr Zieliński | architecture sketch | 3 Nov | done |
| Anna Kowalczyk | sprint plan | 5 Nov | open |

## To be confirmed

- **Go-live date:** Brightwater IT has since proposed 15 April 2027 because of the MedRecord integration freeze. To
  be decided at the steering meeting on 18 November.
