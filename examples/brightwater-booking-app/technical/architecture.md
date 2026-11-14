---
title: Architecture
type: note
tags: [architecture]
created: 2026-11-09
updated: 2026-11-09
sources: [../sources/diagrams/2026-11-03-architecture-whiteboard.png]
status: draft
---

# Architecture

First draft from Piotr's [whiteboard sketch](../sources/diagrams/2026-11-03-architecture-whiteboard.png.md)
(2026-11-03). Platform choice: [decision 0001](../decisions/0001-react-native-on-client-azure.md).

| Component | Technology | Talks to |
|---|---|---|
| Mobile app | React Native | API gateway |
| API gateway | Azure API Management | booking service, notification service |
| Booking service | .NET 8 | MedRecord EHR (FHIR) |
| Notification service | queue-driven | TextFlow SMS, PostgreSQL |
| Database | PostgreSQL, EU region | — |

External systems → [integrations](integrations.md).

> [!assumption]
> The booking service also reads and writes PostgreSQL; the sketch only draws an arrow from the notification service.
> See [open-questions.md](../open-questions.md) Q5.

Not decided: a Redis cache for time slots (Q4).
