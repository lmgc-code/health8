# health8 - Detailed Design Document (Vertical)

> FHIR and openEHR over one canonical clinical record

Per-unit detailed design documents live beside each service and app
(`health8-{svc}/DESIGN.md`). This document covers what is only visible at the
vertical level: the service map, the cross-service flows, the vertical
database, authorization and consent, events, and the registration contract.

## 1. Scope & Context

The vertical owns the `health8` PostgreSQL database (created by
`sentin8-cli vertical init`), its services, the SDK facade, its apps and its
runtime registrations. It owns no platform infrastructure.

```mermaid
graph TD
    subgraph tree["aggregation root"]
        CLI["sentin8-cli<br/>vertical init · enroll"]
        CAPT["Sentin8:Captain"]
        PLAT["Sentin8 platform services"]
        subgraph health8["health8 (this vertical)"]
            CDR["Health8:CDR"]
            TERM["Health8:Terminology"]
            CONS["Health8:Consent"]
            FLOW["Health8:Workflow"]
            FHIR["Health8:FHIR"]
            OEHR["Health8:OpenEHR"]
            INT["Health8:Interop"]
            CLI8["health8-cli"]
            APPS["eHealth · eClinician · eAdmin"]
            PG[("health8 database")]
        end
    end
    CLI -->|"creates database + applies init.sql"| PG
    CLI -->|"registers services, scopes, policies, apps"| PLAT
    CAPT -->|"spawns, probes, upgrades"| CDR
    CAPT --> TERM
    CAPT --> CONS
    CAPT --> FLOW
    CAPT --> FHIR
    CAPT --> OEHR
    CAPT --> INT
    CDR & TERM & CONS & FLOW & FHIR & OEHR & INT <--> PG
```

The vertical does **not** own identity, messaging, object storage, scheduling,
workflow or the web front door: each is a platform service.

## 2. Runtime Architecture

**A FHIR write and an openEHR read of the same record** (both facades map to
one canonical store, so a write through one is visible through the other):

```mermaid
sequenceDiagram
    participant C as Client (BFF /proxy/fhir)
    participant F as Health8:FHIR
    participant D as Health8:CDR
    participant B as Sentin8:Bus
    participant O as Health8:OpenEHR
    participant Q as AQL client
    C->>F: POST /fhir/Observation (bearer token)
    F->>F: verify token, Shield gate
    F->>D: POST /v1/entries (the caller's bearer token, forwarded unchanged)
    D->>D: verify the token, tenant context with the caller's user id
    D->>D: entry row, version row, outbox row
    D-->>F: canonical entry
    F->>C: 201 Observation
    D->>B: health8:cdr:entry:created (cdr.outbox, relayed)
    Q->>O: GET /openehr/v1/query/aql
    O->>D: GET /v1/entries/search (the caller's bearer token, forwarded unchanged)
    D->>D: verify the token, tenant context with the caller's user id
    D-->>O: the same canonical entry
    O->>Q: query result
```

**Consent-gated read** (consent is decided in the policy engine and enforced
again in row security):

```mermaid
sequenceDiagram
    participant P as Practitioner (BFF)
    participant F as Health8:FHIR
    participant S as Sentin8:Policy (Shield)
    participant D as Health8:CDR
    participant PG as health8 database
    P->>F: GET /fhir/Patient/{id}
    F->>S: is the action permitted?
    alt no consent grant
        S-->>F: deny
        F-->>P: 403
    else active grant
        S-->>F: permit
        F->>D: GET /v1/entries?subject={id}
        D->>PG: set tenant context (with caller user id), then select
        alt grant row missing or inactive
            PG-->>D: no rows
            D-->>F: empty result
        else active grant row
            PG-->>D: rows
            D-->>F: entries
        end
        F-->>P: bundle
    end
```

**Order fulfilment** (an order placed in Workflow becomes clinical data in the
CDR through an event, not a call):

```mermaid
sequenceDiagram
    participant C as Clinician (BFF)
    participant W as Health8:Workflow
    participant B as Sentin8:Bus
    participant D as Health8:CDR
    participant I as Health8:Interop
    C->>W: POST /v1/orders
    W->>W: Shield gate, order row, task row
    W->>B: health8:workflow:order:placed
    B-->>D: consume (group health8-cdr-orders)
    D->>D: write the ServiceRequest entry
    B-->>I: consume (group health8-interop-outbound)
    I->>I: outbound HL7 v2 ORM to a configured destination
    W-->>C: 201 order
```

**Terminology validation at write time** (the one justified synchronous call
into Terminology):

```mermaid
sequenceDiagram
    participant F as Health8:FHIR
    participant D as Health8:CDR
    participant T as Health8:Terminology
    F->>D: POST /v1/entries (coded element)
    D->>T: POST /fhir/ValueSet/$validate-code
    alt code not in the value set
        T-->>D: invalid
        D-->>F: 422 with an outcome
    else code valid
        T-->>D: valid
        D->>D: write the entry
        D-->>F: 201
    end
```

**Clinical intelligence** (AI runs in the platform; the vertical only
consumes it through events):

Clinical intelligence is provided by Sentin8:AI and consumed through events.
No Health8 service contains AI logic: an event triggers a function module, the
module calls Sentin8:AI, and the result is written back to the record as a new
entry attributed to the module.

```mermaid
sequenceDiagram
    participant D as Health8:CDR
    participant B as Sentin8:Bus
    participant FN as Sentin8:Func
    participant AI as Sentin8:AI
    D->>B: health8:cdr:entry:created
    B-->>FN: trigger (group health8-ai-summarizer)
    FN->>AI: summarization request
    AI-->>FN: summary
    FN->>D: POST /v1/internal/func/read-entry (context)
    FN->>D: POST /v1/entries (a draft entry)
```

Guardrails:

- A module processes only data the triggering context may read.
- A trigger is deduplicated on the event's idempotency key.
- A result is attributed to the module's workload identity and recorded in the
  audit trail.
- A result is written as a draft, never as a change to existing clinical data.

## 3. Data Model

One database (`health8`), one schema and one database role per service:

```mermaid
erDiagram
    CDR ||--o{ SUBJECTS : "cdr.subjects"
    CDR ||--o{ ENTRIES : "cdr.clinical_entries"
    CDR ||--o{ DOCUMENTS : "cdr.documents"
    CDR ||--o{ VERSIONS : "cdr.versions"
    CONSENT ||--o{ GRANTS : "consent.consent_grants"
    SUBJECTS ||--o{ ENTRIES : "subject_id"
    SUBJECTS ||--o{ DOCUMENTS : "subject_id"
    SUBJECTS ||--o{ GRANTS : "patient_id"
    ENTRIES ||--o{ VERSIONS : "entry history"
```

| Schema | Owner | Holds |
|---|---|---|
| `cdr` | Health8:CDR | Subjects, entries, documents, versions, the search index |
| `terminology` | Health8:Terminology | Code systems, concepts, value sets, concept maps |
| `consent` | Health8:Consent | Consents, materialized grants, the audit trail |
| `workflow` | Health8:Workflow | Tasks, orders, slot claims |
| `fhir` | Health8:FHIR | FHIR-specific metadata (search parameters, id mapping) |
| `openehr` | Health8:OpenEHR | Templates, archetypes, the id mapping |
| `interop` | Health8:Interop | HL7 destinations, export jobs, subscriptions |

The only cross-schema read is the CDR's SELECT-only grant on
`consent.consent_grants`, declared in the CDR's registration.

## 4. API Surface

| Surface | Route prefix | Audience |
|---|---|---|
| Canonical API | `/v1/subjects`, `/v1/entries`, `/v1/documents` | The facades (vertical-internal) |
| FHIR REST | `/fhir/{type}/{id}` | Clinicians, patients, SMART apps |
| openEHR REST | `/openehr/v1/...` | openEHR clients |
| Terminology operations | `/fhir/CodeSystem/$...`, `/fhir/ValueSet/$...` | The facades, terminology users |
| Workflow | `/v1/tasks`, `/v1/orders`, `/v1/appointments` | Clinicians, patients |
| Consent | `/v1/consents`, `/v1/consent-grants` | Patients, staff |
| Interop | `/fhir/$export`, `/hl7` (MLLP) | Export clients, HL7 senders |

Every route sits behind the platform authorization pipeline. Admin pages are
served at `/v1/admin/ui/{page}` with data at `/v1/admin/{resource}`.

## 5. Cross-Cutting Concerns

- **Authorization**: extract bearer, verify, resolve tenant, feature gate,
  Shield decision, tenant context, execute, audit. The scope claim pre-filters;
  Shield decides.
- **Tenant isolation**: row security enabled and forced on every tenant table,
  one policy per command, with a write check on every insert.
- **Holder scope**: the tenant context carries the caller's Sentin8:Auth user id,
  so patient-data policies can compare it. When a facade calls the CDR, the
  caller's bearer token travels with the call and the CDR reads the user from
  it.
- **Workload identity**: a service's TLS client certificate is its identity on
  every service-to-service call; there is no machine token.
- **Events**: written to the service's own outbox in the same transaction as the
  change, then relayed to the Bus.
- **TLS**: every listener is post-quantum TLS through the platform.

## 6. Failure Modes & Recovery

```mermaid
flowchart TD
    A["Service crashes mid-transaction"] --> B["Transaction rolls back"]
    B --> C["No partial write: entry, version and outbox row are atomic"]
    D["Bus relay fails"] --> E["Outbox row stays unreplayed"]
    E --> F["Retry with backoff"]
    F -->|still failing| G["Dead letter after max attempts"]
    G --> H["Operator replays"]
    F -->|Bus back| I["Row marked relayed"]
```

A failed event delivery never loses the change it describes: the outbox row
holds the complete payload until the Bus accepts it.

## 7. Concurrency & Performance Model

Each service runs on the platform shell: a capped connection pool (at most
three connections), one Bus client, and one Shield engine shared from the
shell. Mutations take a row lock inside their transaction. Search reads the
typed index, never the document body.

## 8. Invariants, Insecure-Defaults Rejected, Unsafe Rationale

1. The CDR is the only writer of the canonical tables.
2. A version row is immutable.
3. A patient's data is invisible without a holder link or an active grant.
4. No service role bypasses row security.
5. Event payloads are self-contained.
6. Facades hold no grant on the `cdr` schema.

Rejected: a shared single schema across all services; a policy without a write
check; a machine token in place of certificate identity. The vertical contains
no unsafe code.

## 9. Testing Strategy

```mermaid
graph TD
    U["Unit: schema, registration, policy text"] --> I["Integration: route and contract tests"]
    I --> E["End to end: browser only, through the BFF"]
```

End-to-end tests drive the apps in a browser through the BFF proxy only. No
test reads the database directly or calls a service directly.

## 10. Open Questions

- Whether a cross-version FHIR read should report each untranslated element.
- How the search index scales for record sets in the tens of millions.
