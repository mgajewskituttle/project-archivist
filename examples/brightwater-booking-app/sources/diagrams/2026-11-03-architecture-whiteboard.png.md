---
title: Architecture whiteboard sketch
type: source
original: ./2026-11-03-architecture-whiteboard.png
origin: photo of Piotr Zieliński's whiteboard draft, action item from the kickoff
original_language: en
received: 2026-11-09
tags: [architecture, diagram]
---

## Summary

Hand-drawn first draft of the system architecture by Piotr Zieliński (Kodlab), dated 3 November.
The React Native mobile app calls an Azure API Management gateway, which routes to a .NET 8 booking service and a
queue-driven notification service. The booking service talks to the MedRecord EHR over FHIR; the notification service
sends SMS through TextFlow. A PostgreSQL database in an EU region is drawn below the notification service.
External systems are marked in red. A note at the bottom asks whether time slots should be cached in Redis.

## Key facts

- Components: mobile app (React Native) → API gateway (Azure APIM) → booking service (.NET 8) and notification
  service (queue-driven)
- External: MedRecord EHR (FHIR) from the booking service; TextFlow SMS from the notification service
- Database: PostgreSQL, EU region; the only arrow into it comes from the notification service
- Open note on the sketch: "cache for slots - Redis?"

## Used in

- [technical/architecture.md](../../technical/architecture.md)
- [open-questions.md](../../open-questions.md) — Q4, Q5
