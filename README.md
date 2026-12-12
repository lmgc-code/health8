# Health8 - Interoperable Clinical Data Platform

> FHIR and openEHR over one canonical clinical record, on the Sentin8 platform

## Badges

[![License: Apache 2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](../LICENSE)
[![Docs](https://img.shields.io/badge/docs-read-3aa757.svg)](https://health8.dev)
[![Website](https://img.shields.io/badge/website-health8.dev-1a73e8.svg)](https://health8.dev)

## 1. Summary

Health8 is a multi-tenant, FHIR-native clinical data platform. It keeps one
**canonical clinical data repository** (the CDR) and exposes it through two
standards facades: a multi-version **FHIR** facade (STU3, R4, R4B and R5) and a
dual-model **openEHR** facade (Reference Model, archetypes, AQL). Around them
sit terminology, interoperability, clinical workflow and consent services. All
platform machinery (identity, storage, messaging, scheduling, the web
front door) comes from Sentin8; the vertical implements only the clinical
domain.

## 2. Motivation

Healthcare systems need to exchange clinical data in published standards, and
no single standard covers every installation. A hospital may run FHIR
applications, a regional system may run openEHR, and both may need the same
patient's record. Building two independent stores would duplicate the record
or force a lossy bridge between them.

Health8 resolves this with one canonical record and a mapping per standard.
Each facade translates its own standard to and from the canonical model, so
both are usable at the same time over the same data, and neither is a degraded
projection of the other.

Patient-directed consent is a second driver. Access to a patient's record is
gated by consent in the authorization layer and again in row security, so a
configuration mistake in one layer cannot expose a record on its own.

## 3. Architecture & High-Level Design

```mermaid
graph TD
    subgraph platform["Sentin8 platform"]
        AUTH["Sentin8:Auth"]
        BFF["Sentin8:BFF"]
        BUS["Sentin8:Bus"]
        STORE["Sentin8:Storage"]
        DASH["Sentin8:Dash"]
    end
    subgraph health8["health8 vertical"]
        APPS["eHealth · eClinician · eAdmin"]
        FHIR["Health8:FHIR"]
        OEHR["Health8:OpenEHR"]
        CDR["Health8:CDR"]
        TERM["Health8:Terminology"]
        CONS["Health8:Consent"]
        FLOW["Health8:Workflow"]
        INT["Health8:Interop"]
        PG[("health8 database")]
    end
    APPS -->|"BFF proxy"| BFF
    BFF --> AUTH
    BFF --> FHIR
    BFF --> OEHR
    BFF --> FLOW
    BFF --> CONS
    FHIR -->|"canonical API"| CDR
    OEHR -->|"canonical API"| CDR
    CDR -->|"code validation"| TERM
    INT -->|"FHIR resources"| FHIR
    FLOW -->|"ServiceRequest"| CDR
    CDR -->|"events"| BUS
    CONS -->|"events"| BUS
    FLOW -->|"events"| BUS
    INT -->|"export artifacts"| STORE
    CDR & TERM & CONS & FLOW & INT <--> PG
    APPS -->|"admin pages"| DASH
```

The CDR is the only writer of the canonical tables. Every other service reaches
clinical data through its API and never through its tables.

## 4. Key Traits and Data Structures

- **Canonical entry**: the atomic clinical statement (what, value, when, who,
  context). Both facades map their resources to and from it.
- **Subject**: the holder of clinical data (a patient, practitioner or
  organization), linked to the Sentin8:Auth user who holds it.
- **Document**: a named, ordered grouping of entries.
- **Version**: an immutable snapshot with an audit trail; FHIR history and
  openEHR contributions both map onto it.
- **Consent grant**: a materialized row that both the policy engine and row
  security test before a patient's record is read.

## 5. Rationale, Trade-offs, and Alternatives

- **One canonical model over two native stores**: avoids a duplicated record or
  a lossy cross-standard bridge. The cost is a mapping layer per facade.
- **Facades as separate services**: each standard has its own model, query
  language and versioning. Separate services scale and fail independently and
  keep authorization scopes apart.
- **Holder-scoped row security as a backstop**: consent is decided in the
  policy engine and enforced again at the row. The cost is that every service
  must set the tenant context with the caller's user id.
- **One schema and one database role per service**: follows the platform rule
  and keeps a service's tables reachable only through its role.

## 6. Internal Implementation & Invariants

- A version row is never updated.
- A patient's data is visible only to the patient, to a holder linked to the
  caller, or to a caller with an active consent grant.
- Every event payload is self-contained: a consumer never calls back for the
  data an event describes.
- No service in the vertical bypasses row security.

## 7. Unresolved Questions / Future Designs

- Whether the search index should be rebuilt in the background for very large
  record sets.
- How cross-version FHIR conversion reports elements it cannot translate.

**Architecture & Design:** Health8 and its underlying concepts were designed
by [Hamid Jahanzad](https://github.com/hamidjahanzad).
