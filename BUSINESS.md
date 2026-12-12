# Health8 - Business Requirements & Functionality

> Audience: product owners, business analysts, and anyone evaluating what
> Health8 **does for the business**. For architecture read `README.md`;
> for wire-level detail read `DESIGN.md`.

## 1. Business Purpose

- One clinical record per patient that both major healthcare standards can
  read, so an organization is never forced to choose between them.
- Records exchange with existing hospital systems in the formats they already
  speak.
- Patients decide who may see their record, and the decision cannot be
  bypassed by a configuration mistake.
- Clinicians work orders, tasks and appointments in one place.
- New clinical applications connect through published standards instead of
  custom integration.

## 2. Business Scope (What the Service Provides)

| Capability | What it provides |
|---|---|
| Clinical record | A durable, versioned record of every clinical fact |
| FHIR access | Read and write clinical data in FHIR, in four published versions |
| openEHR access | Read and write clinical documents in openEHR, with template-based data entry and query |
| Terminology | Validation and lookup of clinical codes and value sets |
| Interoperability | HL7 v2 messaging, C-CDA documents, bulk export, event subscriptions |
| Workflow | Orders, tasks, care plans and appointment booking |
| Consent | Patient-directed permissions, data minimization, an audit trail |
| Applications | A patient portal, a clinician workspace and an admin console |

**What the vertical does NOT own**:

| Concern | Owner |
|---|---|
| User identity and sign-in | Sentin8:Auth |
| Messaging between services | Sentin8:Bus |
| File and object storage | Sentin8:Storage |
| Scheduled work | Sentin8:Cron |
| Multi-step orchestration | Sentin8:Flow |
| Web front door | Sentin8:BFF and Sentin8:Proxy |
| Image storage and viewing (DICOM) | Out of scope |
| Billing and claims adjudication | Out of scope |

## 3. Business Capabilities

| Area | Capability | Business rule |
|---|---|---|
| Record | Record a clinical fact | Every fact carries who recorded it, when, and in which standard |
| Record | Correct a record | Earlier versions are kept and remain readable |
| Record | Remove a record | The record leaves the live view; its history is kept |
| FHIR | Search | A search returns only records the caller may see |
| openEHR | Structured entry | A document is accepted only when it matches its template |
| Terminology | Code validation | A coded fact is rejected when its code is not in the allowed set |
| Workflow | Order | An order moves through its lifecycle and cannot skip states |
| Workflow | Appointment | A slot is booked once; a second booking of the same slot is refused |
| Consent | Grant | A patient grants access to a named party for a stated purpose |
| Consent | Revoke | A revoked grant takes effect immediately |
| Consent | Minimize | A grant limited to one kind of record never exposes another |
| Export | Bulk export | An export contains only what the requester may see |
| Messaging | HL7 v2 | Every received message is acknowledged, and a repeated message is not processed twice |

## 4. Business Events (Outbound)

| Event | Fires when |
|---|---|
| `health8:cdr:entry:created` | A clinical fact is recorded |
| `health8:cdr:entry:updated` | A clinical fact is corrected |
| `health8:cdr:entry:deleted` | A clinical fact is removed |
| `health8:cdr:document:created` | A clinical document is filed |
| `health8:consent:granted` | A patient grants access |
| `health8:consent:revoked` | A patient revokes access |
| `health8:consent:expired` | A grant reaches its end |
| `health8:workflow:order:placed` | An order is placed |
| `health8:workflow:task:completed` | A task is completed |
| `health8:workflow:appointment:booked` | An appointment is booked |
| `health8:terminology:import:completed` | A code system finishes importing |
| `health8:interop:bulkexport:completed` | A bulk export is ready |

Inbound (consumed): `sentin8:auth:user:created` starts a subject's record, and
`sentin8:sys:service:updated` lets each service initialize itself for a tenant.

## 5. Business Rules & Invariants

1. There is one clinical record. The two standards are views of it, not
   separate copies.
2. A correction never erases history.
3. A patient's record is readable only by the patient, by a party the patient
   has authorized, or by an administrator acting under audit.
4. A revoked consent takes effect immediately.
5. A grant limited to a purpose or a record kind never widens access.
6. Every access to a patient's record is attributable to a named user.
7. A repeated message or request is processed once.
8. An export never contains a record the requester could not read directly.

## 6. Target-User Roles & Use Cases

| Role | Uses Health8 to |
|---|---|
| Patient | View their record, manage consents, book appointments |
| Clinician | Search patients, record findings, place orders, manage tasks |
| Clinical administrator | Manage terminology, subscriptions, exports and audit |
| Standards application (SMART or openEHR client) | Read and write clinical data through a published standard |
| Integration engineer | Exchange HL7 v2 and C-CDA with hospital systems |

## 7. KPIs / Success Criteria

- Record reads answer within the latency budget of the platform proxy.
- No unauthorized record read is possible: a denied consent yields zero
  visible rows.
- Message processing is exactly once: a repeated HL7 message changes nothing.
- Export output is complete for the requested set and contains nothing beyond
  the requester's permissions.

## 8. Dependencies & Reliance on Other Services

| Dependency | Relied on for |
|---|---|
| Sentin8:Auth | Sign-in, tokens, user identity |
| Sentin8:BFF | Application access to services |
| Sentin8:Bus | Delivering events between services |
| Sentin8:Storage | Export files and binary resources |
| Sentin8:Cron and Sentin8:Flow | Reminders and multi-step work |
| Sentin8:Dash | Admin pages |

## 9. Acceptance Criteria

1. A clinical fact recorded through FHIR is returned by an openEHR query.
2. A correction keeps the earlier version readable.
3. A clinician without a consent grant receives no patient data.
4. A grant restricted to one record kind returns only that kind.
5. A revoked grant stops access on the next request.
6. An HL7 v2 message creates a clinical record and is acknowledged.
7. A bulk export is delivered as files with a manifest.
8. An appointment slot cannot be booked twice.
