# Research Findings — complete-all-remaining-work

**Purpose**: Resolve every NEEDS CLARIFICATION from plan.md Technical Context before Phase 1 design.
**Method**: Informed decisions grounded in measured project context (constitution v1.7.0, workable-items tool, existing scripts, operator decisions). Each decision lists rationale and alternatives considered.

---

## Decision 1: Language for inventory-gathering implementation

**Decision**: Go, reusing the patterns and module path of the existing `_tools/workable-items` tool (`digital.vasic/vasic/workableitems`).

**Rationale**: The workable-items tool already provides three-valued exit codes (0/1/2 per Honest Instruments), SQLite access at the canonical `docs/workable_items.db` path, and sub-project identifier roster logic. Reusing it keeps the stack homogeneous, avoids adding a new language, and lets the inventory code share the existing `wi` internal package.

**Alternatives considered**:
- **Bash** (rejected): Complex parsing of multiple spec formats (markdown front-matter, task lists, continuation docs) and SQLite access is error-prone in bash and would duplicate the Go tool's capabilities.
- **Python** (rejected): Not part of the core toolchain for this tooling; adds a dependency with no benefit over Go.

**Impact on NEEDS CLARIFICATION #1**: Resolved — Go is primary.

---

## Decision 2: Forge API credentials availability

**Decision**: Credentials are NOT assumed present on this host. They are loaded at runtime from the operator's `~/api_keys.sh` (env-var NAME pattern per constitution §11.4.10: credentials never tracked, runtime-load only, per-service file separation). The plan operates in PLAN-ONLY mode until the operator supplies tokens.

**Rationale**: Constitution §11.4.10 forbids committing credentials. `.workable-items-sync.yaml` already states `token_vars: {}` with NAMES only and defaults from the constitution's `config/forge/hosts.tsv`. Enabling live writes is a separate recorded operator decision (§11.4.300 PLAN-ONLY).

**Alternatives considered**:
- Hardcode tokens in scripts (rejected: violates §11.4.10, credentials never tracked).
- Prompt at runtime interactively (rejected: breaks non-blocking automation and scheduled sync).

**Impact on NEEDS CLARIFICATION #2**: Resolved — runtime-loaded from `~/api_keys.sh`, PLAN-ONLY until operator enables.

---

## Decision 3: Export formats beyond markdown

**Decision**: Markdown (existing) + JSON (added for machine parsing by sync logic). CSV considered and deferred.

**Rationale**: Markdown exports already exist (`docs/workable-items/{Issues,Fixed}.md`) and serve human readers. JSON adds machine-readability needed for bidirectional sync comparison and programmatic drift detection. CSV adds little over JSON for this use case and is deferred.

**Alternatives considered**:
- Markdown only (rejected: insufficient for automated sync drift detection).
- JSON only (rejected: loses the human-readable exports already in use).
- CSV (rejected: no advantage over JSON; adds parsing complexity for nested fields).

**Impact on NEEDS CLARIFICATION #3**: Resolved — Markdown + JSON.

---

## Decision 4: Test framework for inventory-gathering code

**Decision**: Go's built-in `testing` package (`go test`), consistent with `_tools/gen` and the workable-items tool (`main_test.go` exists).

**Rationale**: The Go toolchain is already present (Go 1.26.0 measured on this host). Adding a third-party framework introduces a dependency with no compensating benefit for the deterministic verification this feature requires.

**Alternatives considered**:
- testify/ginkgo (rejected: external dependency, no added value over stdlib testing).
- bash bats (rejected: inconsistent with Go stack).

**Impact on NEEDS CLARIFICATION #4**: Resolved — Go stdlib `testing`.

---

## Decision 5: Production target hosts for milosvasic.ru and job_seeker

**Decision**: Not applicable as a host target — this feature is local governance/tooling. Production delivery is via agent-created PRs merged to GitHub main branches (operator decision 2026-11-23/24), then provider-side Pages builds publish the live sites.

**Rationale**: The umbrella root has no server-side CI (§11.4.156); enforcement is local pre-push hooks. `milosvasic.ru` self-publishes via its active `pages.yml` workflow (sole publish path). `vasic.digital` is static HTML. There is no production application host to target for this governance feature.

**Alternatives considered**:
- Identify specific production hosts (rejected: out of scope; no host-related hardcoding permitted per operator directive 2026-09-08).

**Impact on NEEDS CLARIFICATION #5**: Resolved — N/A; delivery via GitHub main + provider Pages.

---

## Decision 6: Inventory output type

**Decision**: Operational procedure — scripts that gather, classify, and record inventory state into the workable-items DB and docs exports; not a delivered user-facing artifact.

**Rationale**: The feature's value is in maintaining an accurate, auditable record of remaining work (FR-001 to FR-005, SC-001 to SC-003). The output is the updated DB/docs state and the traceability of every item to a requirement, not a consumable product artifact.

**Alternatives considered**:
- Delivered spec/report artifact (rejected: duplicates the spec itself; the DB/docs state is the authoritative record).

**Impact on NEEDS CLARIFICATION #6**: Resolved — operational procedure.

---

## Decision 7: Sync interval and latency for bidirectional Docs Chain sync

**Decision**: 24-hour scheduled interval (per `.workable-items-sync.yaml` `interval_hours: 24`), with operator-triggered immediate sync available on demand. Latency is best-effort; no SLA committed in PLAN-ONLY mode.

**Rationale**: `.workable-items-sync.yaml` already declares `interval_hours: 24`. The sync is PLAN-ONLY (dry-run) until the operator enables live writes, so committing to an SLA would be premature.

**Alternatives considered**:
- Real-time/webhook-driven sync (rejected: PLAN-ONLY mode, no forge write capability yet; over-engineering).
- Fixed shorter interval (rejected: arbitrary; 24h is already declared in config).

**Impact on NEEDS CLARIFICATION #7**: Resolved — 24h scheduled + on-demand, best-effort latency.

---

## Summary of resolved NEEDS CLARIFICATION

| # | Question | Decision |
|---|----------|----------|
| 1 | Primary language for inventory-gathering | Go (reuse `_tools/workable-items`) |
| 2 | Forge API credentials on host | Runtime from `~/api_keys.sh`; PLAN-ONLY until enabled |
| 3 | Export formats beyond markdown | Markdown + JSON |
| 4 | Test framework | Go stdlib `testing` |
| 5 | Production target hosts | N/A; GitHub main + provider Pages |
| 6 | Inventory output type | Operational procedure (DB + docs state) |
| 7 | Sync interval / latency | 24h scheduled + on-demand; best-effort |

All NEEDS CLARIFICATION items resolved. Proceed to Phase 1 design.
