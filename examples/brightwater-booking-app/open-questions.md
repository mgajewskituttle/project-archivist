# Open questions

| # | Question | Context / source | Raised | Owner | Status |
|---|---|---|---|---|---|
| Q1 | Is the MedRecord EHR integration in the MVP? | raised at the [kickoff](meetings/2026-10-27-kickoff.md); answered **yes** by [spec v0.3](sources/specs/2026-10-30-requirements-spec-v0-3.pdf.md) INT-1, p. 2 | 2026-10-27 | Claire Morgan | answered |
| Q2 | **Conflict:** go-live 1 March 2027 or 15 April 2027? | 1 March: [kickoff](meetings/2026-10-27-kickoff.md), spec p. 2. 15 April: proposed by Brightwater IT because of the MedRecord freeze until 2027-01-31 ([email](sources/email/2026-11-04-medrecord-freeze-go-live.eml.md)), not signed off. Both kept; decision at the steering meeting 2026-11-18 | 2026-11-09 | Claire Morgan | open |
| Q3 | What is in `call-recording.m4a`? Please add a transcript or summary. | audio not readable ([sidecar](sources/recordings/call-recording.m4a.md)) | 2026-11-09 | — | open |
| Q4 | Cache time slots in Redis? | note on the [whiteboard](sources/diagrams/2026-11-03-architecture-whiteboard.png.md); relevant to NFR-4 (400 bookings/min) | 2026-11-09 | Piotr Zieliński | open |
| Q5 | Which services write to PostgreSQL? | the sketch only draws the notification service → DB; [architecture](technical/architecture.md) assumes the booking service too | 2026-11-09 | Piotr Zieliński | open |
