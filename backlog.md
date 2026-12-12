# Health8 - Implementation Backlog

> Audience: the Health8 maintainers. This file tracks the work to turn the
> Health8 design into a working vertical on the Sentin8 platform. The
> architecture is in `README.md` and `DESIGN.md`; each service and app carries
> its own `DESIGN.md` beside its code.

## Conventions

- **Docs first**: every unit has its `README.md`, `DESIGN.md` and `BUSINESS.md`
  before any of its code is written, and the docs change in the same change
  as the code.
- **Target state only**: no story is a phase, a wave, or a temporary fallback.
  A story is either open or done.
- **Estimate**: `S` is under 1 day, `M` is 1 to 3 days, `L` is over 3 days.
- **Done means**: the unit builds with zero warnings through its
  `make build`, its tests pass, its docs describe it as built, and the group
  rule check passes.
- **IDs**: `H8-<area>-<number>`. Areas: `grp` (group), `sdk`, `cdr`, `term`
  (terminology), `cons` (consent), `flow` (workflow), `fhir`, `oehr`
  `int` (interop), `cli`, `app`, `ops` (enrollment and running).

## Open

| ID | Story | Est | Status |
|---|---|---|---|
| H8-SDK-2 | The SDK carries a typed client for each service's canonical and public API, so the facades and the CLI share one client instead of hand-written calls. | M | open |
| H8-CDR-4 | The CDR registers the admin pages it declares: an overview, and lists of subjects, entries and documents, each with its data route. | M | open |
| H8-TERM-3 | A worker loads a requested vocabulary: it reads the file from Sentin8:Storage, writes the concepts, and reports progress on the import job. The job, its event and its progress route exist. | M | open |
| H8-TERM-4 | The Terminology service registers its admin pages: code systems, value sets, concept maps and imports. | M | open |
| H8-CONS-2 | A grant's purpose limit is enforced: a request states its purpose, and a grant made for one purpose never authorizes a request made for another. The grant stores its purpose today, but no policy reads it. | M | open |
| H8-CONS-4 | The Consent service declares consents, grants and audit pages in its registration. The page definitions and their data routes are still to build. | M | open |
| H8-FLOW-5 | The Workflow service registers its admin pages: tasks, orders and appointments. | M | open |
| H8-FHIR-2 | Search covers a code and a patient today. Still to build: the remaining search parameters, modifiers, prefixes, chained parameters, and the include and reverse-include parameters. | L | open |
| H8-FHIR-3 | The negotiated version is resolved from a query parameter, the Accept header or the environment default, and refuses an unsupported version. Still to build: a capability statement per version, and validation of each resource against its version's definitions. | L | open |
| H8-FHIR-4 | Bundles work: batch and transaction processing, where a transaction applies all of its entries or none. | M | open |
| H8-FHIR-5 | The FHIR facade registers its admin pages: resources, search parameters and history. | M | open |
| H8-OEHR-1 | The openEHR facade serves the EHR surface: open, read and close a record, and update its status. | L | open |
| H8-OEHR-2 | Compositions work: validated against their template, committed with a contribution, and read back. | L | open |
| H8-OEHR-3 | Templates and archetypes are uploaded, listed and used for validation. | M | open |
| H8-OEHR-4 | AQL queries run against the canonical index. | L | open |
| H8-OEHR-5 | The openEHR facade registers its admin pages: EHRs, compositions, templates and archetypes. | M | open |
| H8-INT-1 | The Interop service runs HL7 v2 over MLLP: inbound framing, mapping to resources, acknowledgements, and the message control id as the idempotency key. | L | open |
| H8-INT-2 | Outbound HL7 v2 works: configured destinations, and order events trigger an outbound message. | M | open |
| H8-INT-3 | Bulk Data export works, with paged reads, filters, artifacts in Sentin8:Storage, and a manifest. | L | open |
| H8-INT-4 | C-CDA works: a composition renders as a document, and a document is read into the record. | L | open |
| H8-INT-5 | Subscriptions work, and the SMART conformance document is served. | M | open |
| H8-INT-6 | The Interop service registers its admin pages: destinations, exports and subscriptions. | M | open |
| H8-CLI-1 | The `health8-cli` tool runs its five commands against the public APIs. | M | open |
| H8-APP-1 | Health8:eHealth builds, passes analysis, and reaches the record, consent and appointment routes through the BFF client. | L | open |
| H8-APP-2 | Health8:eClinician builds, passes analysis, and reaches the patient, order and task routes through the BFF client. | L | open |
| H8-APP-3 | Health8:eAdmin builds, passes analysis, and reaches the terminology, route, export and audit routes through the BFF client. | L | open |
| H8-APP-4 | Each app registers its listing so the platform can offer it for sign-in. | M | open |
| H8-OPS-1 | The group enrolls into the local platform: database, roles, schemas, scope grants, policies and app listings. | M | open |
| H8-OPS-2 | The services start under captain and answer their health routes. | M | open |
| H8-OPS-3 | The SDK repository is published, and every service's dependency names its hosted address instead of an on-disk one. | S | open |
| H8-OPS-4 | The proxy-back routes are exercised live: each is called through the platform proxy with an enrolled workload certificate and refused without one, confirming the TLS layer attaches the identity and strips a forged copy. The verification itself is built. | S | open |
| H8-GRP-3 | The group and every child repository carry the license, notice, security and CI files a platform repository carries. | M | open |
| H8-DOC-3 | `AGENTS.md` carries the full group shape for a working vertical. | S | open |
| H8-DOC-4 | An end-to-end suite drives the apps in a browser through the BFF proxy only. | L | open |

## Done

| ID | Story | Est | Status |
|---|---|---|---|
| H8-DOC-1 | Every unit has its documentation set before its code: the group `README.md`, `DESIGN.md` and `BUSINESS.md`; a full set for each of the seven services; a `README.md` for each of the three apps, the CLI and the SDK. Each design document follows the platform's ten-section layout with its diagrams. | L | done |
| H8-DOC-2 | The `design/` folder is removed. Its content is carried by the unit documents, and the earlier design is kept on the `archive/design-docs` branch. | M | done |
| H8-GRP-1 | The group root carries the full vertical shape: `README.md`, `DESIGN.md`, `BUSINESS.md`, `VERSION`, `catalog.json` and a real `Makefile`. | M | done |
| H8-GRP-2 | Every service builds into one shared build folder, so the group fits on disk; `make build`, `make test` and `make clean` cover every child repository. | S | done |
| H8-SDK-1 | The `health8-sdk` repository exists with the canonical clinical model, the wire contracts and the event payloads, and builds with zero warnings. | L | done |
| H8-CDR-1 | The CDR service builds and runs its canonical API: subjects, entries, documents, versioning and the search index, with one row-security policy per command and holder scoping on patient data. | L | done |
| H8-CDR-2 | The CDR's writes are atomic: the row, its version, its index rows and its outbox row are written in one transaction, and a repeated idempotency key returns the original entry. | L | done |
| H8-CDR-3 | The CDR emits self-contained events and serves the two proxy-back endpoints. | M | done |
| H8-CDR-5 | The CDR passes its tests: schema and policy consistency, and the route-against-spec drift guard. | S | done |
| H8-TERM-1 | The Terminology service stores code systems with their concepts, value sets and concept maps. Every tenant table has row security enabled and forced, with one policy per command and a write check on inserts. | L | done |
| H8-TERM-2 | The Terminology operations work: `$lookup`, `$validate-code`, `$expand`, `$translate`, `$subsumes`, `$import` and `$find-matches`. An import request records its job, publishes its event, and reports progress. | L | done |
| H8-TERM-5 | The Terminology service passes its tests: the policy text permits exactly the actions its handlers gate on, every table carries four scoped policies, grants reach only the service role, and the route-against-spec drift guard. | S | done |
| H8-CONS-1 | The Consent service stores FHIR Consents and materializes grants from them. Every tenant table has row security enabled and forced. The audit trail has no update or delete policy, so it cannot be rewritten or erased. | L | done |
| H8-CONS-3 | A consent change and its recompute run in one transaction with the audit row and the outbox row, so a revoked consent leaves no grant in effect. A grant or a revoke publishes its event from that same transaction. | M | done |
| H8-CONS-5 | Only the patient who created a consent can change it, checked against the stored patient user id with no call to another service. A caller without a user identity is refused. | M | done |
| H8-CONS-6 | The Consent service passes its tests: policy text against gated actions, the append-only audit trail, the grants table against the CDR's read contract, recompute ordering, ownership, grants, and the route-against-spec drift guard. | S | done |
| H8-CONS-7 | A grant's record-kind limit is enforced at the row: the CDR admits a patient's entry or document through a grant only when the grant's kinds are empty or contain the row's kind. The Consent service accepts only the nine kinds the CDR can store. The membership test was checked against a real database. | M | done |
| H8-FLOW-1 | The Workflow service runs the task state machine. Each allowed move is declared once, an illegal move is refused as a conflict, and the task row is held under a lock for the check and the change. | L | done |
| H8-FLOW-2 | Appointment booking works. The appointment row and its slot claim are written as one statement, and the claim is unique on the environment and the slot, so a second booking of the same slot is refused by the database. Cancelling releases the slot. | M | done |
| H8-FLOW-3 | Orders work, and a placed order is announced as an event from the same transaction. The CDR consuming that event is not built yet. | M | done |
| H8-FLOW-4 | The reminder proxy-back finds booked visits due a reminder, announces each, and records that it was sent. | M | done |
| H8-FLOW-6 | The Workflow service passes its tests: the state machine table, the row lock, the unique slot claim, slot release on cancel, policy text against gated actions, and the route-against-spec drift guard. | S | done |
| H8-OPS-5 | The three proxy-back routes (two in the CDR, one in Workflow) verify the caller from its TLS client certificate against the registry of enrolled workloads loaded at boot. A caller with no certificate, or an unenrolled or disabled workload, is refused. The tenant comes from the verified request, never from the body, and a body naming unknown fields is refused. | M | done |
| H8-FHIR-1 | Create, read, version read, replace, delete and history work against the CDR, with the caller's bearer token forwarded on every call so the CDR's consent test sees the person who asked. Optimistic concurrency is checked when the caller names the version it expects. The facade keeps no resource id mapping of its own: an entry's source id is the FHIR id. | L | done |
| H8-FHIR-6 | The FHIR mapping is tested on its own: a resource goes to a canonical entry and back with its type, code, patient, time and id intact; a status word that is not understood is refused rather than stored; a resource with no patient is refused; and a later version's type is refused under an earlier version. | M | done |
| H8-FHIR-7 | The FHIR facade passes its tests: the policy text against the gated actions, every handler forwarding the caller's token, no clinical table owned, no grant on the CDR schema, refusal when the CDR cannot be addressed, and the route-against-spec drift guard. | S | done |
