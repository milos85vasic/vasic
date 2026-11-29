# Implementation Plan: complete-all-remaining-work
**Branch**: `[028-implement-all-remaining-work]` | **Date**: 2026-11-29 | **Spec**: specs/028-implement-all-remaining-work/spec.md
**Input**: Feature specification from `specs/028-implement-all-remaining-work/spec.md`
## Summary
Primary requirement: inventory every existing spec, pending work item, workable item, continuation doc, and memory artifact across the umbrella root and all sub-projects (including milosvasic.ru and job_seeker); produce a single specification capturing all remaining work; then execute all remaining work through agent-created pull requests reviewed and merged into main branches, verified with deterministic machine-produced evidence, and tracked bidirectionally via the workable-items system and Docs Chain. Technical approach: shell-based inventory scripts, Go workable-items tool (SQLite), pre-push gates (E, 0–6), verification scripts (14 registered), agent PR system per operator decision 2026-11-23/24.
## Technical Context
<!--
  ACTION REQUIRED: Replace placeholders with actual technical details.
  Mark unknown items as NEEDS CLARIFICATION.
-->
**Language/Version**: Multi-language — Go (workable-items tool at _tools/workable-items), bash (scripts/*.sh, pre-push-gates), Node 26.8.1 (_tests/), Python 3.14.4; NEEDS CLARIFICATION: which language is primary for the inventory-gathering implementation.
**Primary Dependencies**: workable-items Go tool, sqlite3 (docs/workable_items.db), pre-push-gates.sh, verification scripts (scripts/verify-*.sh), constitution submodule (submodules/constitution), forge remotes (GitHub, GitLab, Gitea/Codeberg/m3w, GitFlic, GitVerse); NEEDS CLARIFICATION: forge API credentials/tokens available on this host.
**Storage**: SQLite DB at docs/workable_items.db (system of record), markdown exports at docs/workable-items/{Issues,Fixed,Issues_Summary,Fixed_Summary}.md, forge issue mirrors; NEEDS CLARIFICATION: desired export formats beyond markdown (JSON/CSV).
**Testing**: 8 pre-push gates (E, 0–6) via scripts/pre-push-gates.sh; 14 verification scripts in scripts/check-registry.tsv; harness self-validation (_tests/run-harness-selfvalidation.sh); NEEDS CLARIFICATION: additional test framework for inventory-gathering code.
**Target Platform**: Linux server (this host: Go 1.26.0, Node 26.8.1, system Python 3.14.4, ffmpeg 8.0.1, podman); containers via submodules/containers (§11.4.76); NEEDS CLARIFICATION: production target hosts for milosvasic.ru and job_seeker.
**Project Type**: governance/process + cross-cutting tooling (not a library, CLI, or web service per se); NEEDS CLARIFICATION: whether inventory output is a delivered artifact or an operational procedure.
**Performance Goals**: deterministic verification (not performance-critical); NEEDS CLARIFICATION: sync interval and acceptable latency for bidirectional Docs Chain sync.
**Constraints**: constitution v1.7.0 governs all work; content boundary (private submodules workshop/ai_interviewing/monetization inventoried by path only, no content copied — FR-012); no force-push / --force-with-lease / +ref / history rewrite (§11.4.113); CONTINUATION.md updated in same commit as every non-trivial state change (§12.10); workable-items sync currently PLAN-ONLY (dry-run) per .workable-items-sync.yaml; enabling live writes is a separate operator decision.
## Constitution Check
*GATE: Must pass before proceeding. Re-check after design phase.*
| Principle | Status | Notes |
|-----------|--------|-------|
| Evidence-Based Claims | PASS | Inventory driven by measurable sources (specs/, docs/workable_items.db, CONTINUATION.md); no guessing about work status. |
| Honest Instruments | PASS | Gates report state 0/1/2; verification distinguishes "found broken links" from "could not run"; no collapsed passes. |
| Governance Fidelity | PASS | Constitution submodule is single source of truth; carriers point here via ## INHERITED FROM ; no weakening or overriding. |
| Isolation by Default | PASS | New gates (inventory, sync) require mutation-paired proofs; assertions execute behaviour, not grep strings. |
| Comprehensive Documentation | PASS | CONTINUATION.md updated per §12.10; every status names its re-derivation command. |
| Environment Adaptability | PASS | Paths/endpoints derived at run time via _tools/containers/cmd/port-discover; env vars available for override. |
| Authored Curriculum | PASS | N/A to this feature (no knowledge areas published); ai_interviewing remains the reference implementation. |
| Published Means Served | PASS | Workable-item state in DB is what is served via docs exports and forge mirrors; listings exclude withheld items with reason. |
| Derived Presentation | PASS | N/A to this feature (no visual identity/tokens involved). |
| Standalone Cloneable | PASS | workable-items tool is cloneable, buildable, runnable on its own; ships paired mutation proof. |
| Source Is Not Served | PASS | Claims distinguish source (DB/docs) from served product (forge issues / live sites); no conflation. |
| A Snapshot Licenses Only Itself | PASS | No determined negative from stale snapshot; sync detects staleness and reports could-not-determine. |
| A Gate's Population Is Part of Its Claim | PASS | Inventory set justified independently (all specs/, all workable items); population stated in output. |
| An Exemption Is a Claim That Can Expire | PASS | Workable-item exemptions carry REASON:/BASELINE:; re-validated on subject change. |
| A Screen's Precision Is Not Its Recall | PASS | Verification results state recall or UNKNOWN; no unverifiable defect counts. |
| A Gate Cannot See a Displacement Larger Than Its Window | PASS | Bounded-window checks state their bound; not sole instrument over population. |
| A Rule Enforced by Nothing Is Not a Rule | PASS | Every rule names its enforcing check (pre-push gates, verification scripts, claim ledger). |
| Reproduce Before Repairing | PASS | Inventory reproduces current state before classifying; no repair without confirmed mechanism. |
| Never Mutate Shared State With a Whole-Tree Command | PASS | Explicit path staging; no blind git add . / checkout -- / stash on shared tree. |
| Shared-Tree Discipline Is Wider Than `stash` | PASS | Discipline enforced by review; PreToolUse guard does not block checkout/restore/stash/clean/add -A (measured rc 0). |
| A Statistic a Fix Can Overshoot Requires a Two-Sided Check | PASS | Sync drift checked both directions (DB vs forge); paired controls prove pass and fail arms. |
| A Restart Runs What Was Built | PASS | N/A to this feature (no service restart involved). |
| A Capability With Measured Harm Ships Off | PASS | N/A (no capability with measured harm introduced). |
| Non-Readable Is Indistinguishable From Nonexistent | PASS | Content boundary: private submodule paths named but content not copied; existence oracle prevented. |
| Security Headers Come From the Served Bytes | PASS | N/A (no HTTP service introduced by this feature). |
| A Cache in Front of a Filtered Read Re-Runs the Filters | PASS | Sync re-applies redaction/publication/access checks on every hit; errors not cached. |
| The Content Boundary Is a Standing Invariant | PASS | Private content never enters public repo; verify-content-boundary.sh RED BY DESIGN, not silenced. |
| Stage the Pointer and Its Manifest Together | PASS | Gitlink bumps paired with helix-deps.yaml refs in one change (C9). |
| A Decision, Once Executed, Updates Its Carriers | PASS | Executed decisions propagate to carriers and CONTINUATION.md in same commit. |
| Shell Idioms Must Survive `pipefail` | PASS | No producer \| grep -q patterns; capture-first or here-string used. |
| Quality Over Speed | PASS | 60% RAM cap; TDD where possible; lint/typecheck before done. |
| Sub-Projects Are Bound to This Constitution | PASS | All sub-projects (milosvasic.ru, job_seeker, workshop, ai_interviewing, etc.) bound to this constitution file as single source of truth. |
## Project Structure
### Documentation (this feature)
```text
specs/028-implement-all-remaining-work/
├── spec.md              # Feature specification
├── plan.md              # This file
├── research.md          # Phase 0 research findings (NEEDS CLARIFICATION resolutions)
├── data-model.md        # Phase 1 data model (workable-item sync entities)
├── contracts/           # Phase 1 interface contracts (if any)
├── quickstart.md        # Phase 1 validation guide
└── tasks.md             # Task breakdown (/speckit.superspec.tasks output)
```
### Source Code (repository root)
```text
scripts/                       # pre-push-gates.sh, verify-*.sh (existing)
_tools/workable-items/         # Go workable-items tool (existing)
docs/workable_items.db         # SQLite system of record (existing)
docs/workable-items/           # markdown exports (existing)
.submodule/constitution/       # universal constitution (existing)
```
**Structure Decision**: No new top-level source directories. This feature is operational: it uses existing scripts, the existing workable-items Go tool, and existing docs/. New artifacts are confined to `specs/028-implement-all-remaining-work/` (research.md, data-model.md, contracts/, quickstart.md) plus any inventory scripts added under `scripts/`.
## Execution Strategy
<!--
  This section identifies HOW tasks should be executed, feeding into /speckit.superspec.tasks
  and /speckit.superspec.execute commands.
-->
### TDD Requirements
- [ ] Inventory-gathering script: [TDD] — complex parsing of multiple spec formats, workable-items DB, and continuation docs with many edge cases.
- [ ] Bidirectional sync logic: [TDD] — conflict resolution (DB wins), redaction/publication/access checks on every sync hit.
### Parallel Execution Opportunities
- [ ] Inventory of umbrella specs/ and job_seeker/specs/ have no shared files or dependencies — parallelizable.
- [ ] Workable-items DB inventory and docs export inventory are independent — parallelizable.
- [ ] Private-submodule (workshop, ai_interviewing, monetization) path-only inventory can proceed in parallel with public inventory.
### Human Checkpoints
1. After foundational setup — verify project structure and dependencies are correct; confirm forge credentials availability.
2. After each user story — verify behavior matches acceptance scenarios (SC-001 to SC-010).
3. After all stories — run full pre-push gate suite (E, 0–6) and verification scripts before polish phase.
4. Before merge — final review against spec and constitution (independent review per §11.4.142).
### Review Gates
- [ ] Inventory script logic: review before integrating into pre-push or CI flow.
- [ ] Sync conflict-resolution (DB wins): security-sensitive; review before integration.
- [ ] Data model changes (workable-item entities): review before migration of docs exports.
## Complexity Tracking
> **Fill ONLY if Constitution Check has violations that must be justified**
| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| (none) | — | — |
