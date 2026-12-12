# AGENTS.md - Health8 Operating Rules

> Binding for all AI agent work opened in the `health8/` repo. Inherits the
> platform rules from the aggregation root `../AGENTS.md` (the canonical
> file); this file carries the shared digest below plus the health8-specific
> facts and invariants. Nothing here loosens a platform rule.


## Identity and kind

- Domain unit: **vertical** under construction - healthcare. Each service, the
  SDK facade, the CLI and each app is its own sibling git repository under
  `health8/`. The group `Makefile` builds them in dependency order into one
  shared build folder.

## What exists

- `README.md`, `DESIGN.md`, `BUSINESS.md` - the group overview, the vertical
  design and the business requirements.
- `backlog.md` - the local implementation backlog.
- `catalog.json`, `VERSION` - the service catalog and the group version.
- `health8-sdk/` - the namespace facade: the canonical clinical model, the
  wire contracts and the event payloads.
- `health8-cdr/`, `health8-terminology/`, `health8-consent/`,
  `health8-workflow/`, `health8-fhir/`, `health8-openehr/`,
  `health8-interop/` - the services.
- `health8-cli/`, `health8-ehealth/`, `health8-eclinician/`,
  `health8-eadmin/` - the vertical tool and the apps.
- `logo/`.

## Binding rules for this stage

1. **Docs first.** A unit's `README.md`, `DESIGN.md` and `BUSINESS.md` are
   written before its code, and change in the same change as the code. Each
   carries the design that was written for it; there is no separate design
   folder.
2. **Docs follow `documents.md`** (the Documentation Specification at the
   aggregation root): greenfield, reality over plans, no history or dates,
   a diagram for every mechanism, the ten-section design layout.
3. **A unit is built only against its docs.** Where the code and a doc
   disagree, the doc changes first and the code follows.
4. **The SDK is pinned by tag.** Every service and the CLI name the
   `health8` facade by git tag, never by a local path. A change to the SDK is
   committed and tagged before a service that needs it is built.
5. **One shared build folder.** Build through the group `Makefile` or with
   `CARGO_TARGET_DIR` set to the shared folder; a per-service build folder
   does not fit on disk.
6. **Work in the local `backlog.md`.** A story there is the unit of work; it
   moves from open to done only when built, tested and documented.
7. The shared digest below already binds: English only, no em-dash, no
   machine-absolute paths, no service counts / no language names in prose,
   `.tmp/` scratch discipline.

<!-- AGENTS-DIGEST-START -->
## Platform Rules Digest

The binding rule set, restated compactly. This block is the embeddable
source of truth: every domain-unit group (`{group}/AGENTS.md` in each
vertical and extension repo) carries it verbatim - verified by
`scripts/check-agents-md.sh`. The sections below the digest expand these
rules; when the digest and a long section disagree, the long section wins
and the digest is repaired.

- **English only** in all communication and all written artifacts.
- **No em/en-dash** (U+2014/U+2013) in any repo artifact - use a spaced
  plain hyphen. Range and compound hyphens keep plain `-`.
- **No machine-absolute paths** (`/home/...`, `/Users/...`, drive letters)
  in any artifact - repo-relative or runtime-resolved references only;
  dependency pins by git tag, never local path deps or `[patch]` shims.
- **Scratch files only under `.tmp/`**; never pipe raw output into the
  transcript - redirect to a `.tmp/` file, then read a small window.
- **Terminal discipline**: no `!` inside double quotes; check every
  command's result before continuing; chain defensively.
- **Design-first**: no implementation without a design-doc update + a
  `backlog.md` story + the service `README.md`/`DESIGN.md`/`BUSINESS.md`
  refresh, in the same change as the code. Comments reference `DESIGN.md`.
- **Documentation follows `documents.md`**: greenfield, reality over plans,
  no migrations/history/dates in docs, rustdoc standard for public items.
- **No service counts and no implementation-language names** in doc/site
  prose ("eleven services", "Rust service", "Built with Rust" badges are
  banned); literal make targets, file names, and code-fence hints are fine.
- **Target state only** - no phases, waves, transitional defaults, or
  partial ships.
- **SDK version discipline**: platform SDK is `1.0.x`; only the patch
  component changes without owner approval; pins propagate by git tag.
- **Event names**: `vertical:service:resource:operation`, colon-separated,
  no dots. Scope names follow the same shape.
- **Zero vertical references in the platform group**; verticals never touch
  the platform database; every cross-service edge rides one of the four
  planes (`acme`/`auth`/`sys`/`bus`), one-way, never on the request path.
- **Restarts/deploys only via the group Makefile wrappers** (Sentin8:Captain
  under the hood); no `pkill`/`kill`/direct CLI when a make target exists.
- **Compile only via make targets** (`make build` at group root, the
  service repo's `make build`); never run `cargo build/check/clippy`
  directly; a warning-emitting build is not acceptable.
- **No migration code** - greenfield; change the `CREATE TABLE` schema and
  structs, re-run init; `sqlx::query!` caches are committed per repo.
- **E2E is UI-only** through the browser + BFF proxy; no direct SQL, no
  direct backend calls, no auth bypass in tests.
- **Tenant isolation is mandatory**: RLS + `FORCE ROW LEVEL SECURITY` on
  every tenant table, `set_tenant_context` awaited on the same connection,
  explicit `env_id` filters, Shield (`sentin8-policy`) decides authorization
  from live-resolved roles, `scope` only pre-filters.
- **Persistence via Sentin8:DB / Sentin8:Storage only**; secrets as
  references; capped connection pools; each service its own schema, its own
  PostgreSQL role - cross-schema reads declared `cross_schema_grants`,
  never blanket.
- **Service data access order**: membus refresh → Bus event → owner HTTP
  API; never another service's tables; events self-contained in payload;
  triggers declared in `vertical-registry.json`, registered at enroll.
- **Domains derive from `SENTIN8_DOMAIN`** - nothing hardcoded; Sentin8:Proxy
  is the single ingress; post-quantum TLS exclusive via `sentin8-tls`.
- **Flutter**: one shared package (`sentin8/sentin8-flutter`); apps never
  call backends directly - always `Bff8ApiClient` through Sentin8:BFF.
- **Group repos**: services/apps are sibling child repos, facade SDKs are
  separate tag-pinned git repos; registration via `catalog.json` +
  `service-registration.json` + the binary's `--print-registration`, applied
  by `sentin8-cli vertical init` / `vertical enroll`.
<!-- AGENTS-DIGEST-END -->
