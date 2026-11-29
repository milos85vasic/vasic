# Feature Specification: complete-all-remaining-work
**Feature Branch**: `[028-implement-all-remaining-work]`
**Created**: 2026-11-29
**Status**: Draft
**Input**: User description: "Gather all existing specs for milosvasic.ru work and job_seeker solution, all specs we havent impemented fully, all pending work we have, all of workable items, continaution docs and any memro ythere may be - inside this umberlla or projects individially, then create full specification for implementing all work left towards fully LIVE tested, validated and verified products! All work MUST BE merged into main branches using our PRs system where PRs will be created by agents, reviwed and merged into the main!!! We do the same frm the Claude Code sessions! All work MUST BE fully done, LIVE and FULLY DETERMINISTICALLY tested, validated and verified against rock-solid MACHINE-PRODUCED evidence with no gaps or shortcomings left, no nay issues or bugs, no AI slop or bluff of any kind or form anywhere! No work can be ignored, skipped or forgotten! All work MUST BE full tracked through our workable items System and always in real time up to date in main Sqlite DB, workanble items docs and all of its mandatory exports, GitHub Issues, GitLab, Gitea (Codeberg and m3w) Issues, GitFlic and GitVerse Issues too! Sync MUST BE ALWAYS full and bidierectional with heavy use of Docs Chain Solution we have! Anything we spot MUST BE tracked for fixing, polishing and deep exhaustive investiogation! Wherever is possible we MUST perform additional deep web researches for addituional materials we could use or incorporate!"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Inventory all existing work across the umbrella and sub-projects (Priority: P1)
As a project steward, I want a complete, single inventory of every existing spec, pending work item, workable item, continuation doc, and memory artifact across the umbrella root and every individual project (including milosvasic.ru and job_seeker), so that no work is ignored, skipped, or forgotten.
**Why this priority**: This is the foundational step — without a complete inventory, remaining work cannot be specified, planned, or tracked.
**Independent Test**: Can be fully tested by running the inventory gather process and verifying every spec directory under `specs/`, every workable-item record in `docs/workable_items.db`, every continuation doc, and every memory artifact is accounted for in a single consolidated listing.
**Acceptance Scenarios**:
1. **Given** the umbrella root and all sub-projects, **When** the inventory is gathered, **Then** every spec directory under `specs/` (001–027) and under `job_seeker/specs/` (001) is listed with its implementation status.
2. **Given** the workable items system, **When** the inventory is gathered, **Then** every open issue in `docs/workable-items/Issues.md` and every record in `docs/workable_items.db` is listed.
3. **Given** continuation docs and memory artifacts, **When** the inventory is gathered, **Then** `CONTINUATION.md` at the umbrella root and in each sub-project, plus all memory artifacts, are listed with their last-updated timestamps.
4. **Given** the inventory output, **When** reviewed, **Then** every item is classified as implemented, partially implemented, or not implemented, with the classification rationale recorded.

### User Story 2 - Create a full specification for all remaining implementation work (Priority: P1)
As a project steward, I want a single, comprehensive specification that captures every remaining piece of work needed to bring all products (milosvasic.ru, job_seeker, and all umbrella sub-projects) to fully LIVE, tested, validated, and verified state, so that execution can proceed without gaps.
**Why this priority**: This converts the inventory into an actionable, bounded specification that drives all downstream planning and execution.
**Independent Test**: Can be fully tested by reviewing the produced specification and confirming every inventory item classified as partially implemented or not implemented maps to at least one requirement or acceptance scenario in this spec.
**Acceptance Scenarios**:
1. **Given** the completed inventory, **When** the specification is written, **Then** every unimplemented or partially-implemented spec, pending work item, and workable item is represented as a requirement.
2. **Given** the specification, **When** a reviewer audits it, **Then** no remaining work item identified in the inventory is omitted without an explicit, documented exclusion rationale.
3. **Given** the specification, **When** it is used to generate a plan, **Then** every requirement traces back to a specific inventory source (spec, workable item, continuation doc, or memory artifact).

### User Story 3 - Execute all remaining work through the agent PR system (Priority: P2)
As a project steward, I want every remaining work item implemented via agent-created pull requests that are reviewed and merged into main branches, following the same process as Claude Code sessions, so that all work is subject to independent review before integration.
**Why this priority**: This is the delivery mechanism — all work must flow through the PR system with review, never committed directly to main without review.
**Independent Test**: Can be fully tested by verifying every implementation change reaches main via a pull request that was created by an agent, reviewed, and merged, with no direct-to-main commits bypassing review.
**Acceptance Scenarios**:
1. **Given** a requirement from this specification, **When** an agent implements it, **Then** the change is submitted as a pull request against the relevant main branch.
2. **Given** a pull request, **When** it is reviewed, **Then** the review is recorded and the PR is either merged to main or rejected with feedback.
3. **Given** a merged PR, **When** the change reaches main, **Then** the workable item record is updated to reflect implementation status.

### User Story 4 - Verify all work with deterministic, machine-produced evidence (Priority: P2)
As a project steward, I want every implemented feature fully tested, validated, and verified against rock-solid, machine-produced evidence, with deterministic results, no gaps, no bugs, and no AI slop or bluff, so that products are genuinely LIVE and production-quality.
**Why this priority**: This is the quality bar — nothing counts as done until it is proven with deterministic evidence.
**Independent Test**: Can be fully tested by running the full verification suite (pre-push gates, verification scripts, constitutional rule sweep) and confirming every check reports state 0 (pass) with no skips collapsed into passes, and no unrunnable checks reported as passes.
**Acceptance Scenarios**:
1. **Given** an implemented feature, **When** verification runs, **Then** every gate and script reports a deterministic result (state 0, 1, or 2 — never a collapsed pass).
2. **Given** verification output, **When** reviewed, **Then** every result is backed by machine-produced evidence (command output, logs, test reports) with no unverifiable claims.
3. **Given** the full product surface, **When** verification completes, **Then** no known issue, bug, or gap remains open without a tracked workable item.

### User Story 5 - Track all workable items bidirectionally via Docs Chain (Priority: P2)
As a project steward, I want all workable items tracked in real time in the main SQLite DB, docs exports, and all forge issues (GitHub, GitLab, Gitea/Codeberg/m3w, GitFlic, GitVerse), with full bidirectional synchronization via the Docs Chain solution, so that the system of record is always current everywhere.
**Why this priority**: This ensures the workable items system is the single source of truth and stays synchronized across all platforms in real time.
**Independent Test**: Can be fully tested by creating a workable item in the SQLite DB, triggering synchronization, and confirming the item appears in docs exports and all connected forge issues, and that a change made on any forge flows back to the SQLite DB.
**Acceptance Scenarios**:
1. **Given** a new workable item entered in the SQLite DB, **When** synchronization runs, **Then** the item is exported to docs and mirrored to all configured forge issues.
2. **Given** a change to a workable item on a forge (GitHub, GitLab, etc.), **When** bidirectional sync runs, **Then** the change is reflected back in the SQLite DB and docs exports.
3. **Given** the workable items system, **When** audited, **Then** the SQLite DB, docs exports, and all forge issues show identical, real-time state with no drift.

### User Story 6 - Investigate and research everything spotted for fixing (Priority: P3)
As a project steward, I want every issue, gap, shortcoming, or improvement spotted during this work to be tracked for fixing, polishing, and deep exhaustive investigation, with deep web research performed wherever possible to incorporate additional materials.
**Why this priority**: This ensures continuous improvement and that nothing discovered is lost.
**Independent Test**: Can be fully tested by confirming every spotted item has a corresponding workable item record and that deep web research results are incorporated where applicable.
**Acceptance Scenarios**:
1. **Given** a spotted issue during inventory or implementation, **When** it is tracked, **Then** a workable item is created with classification (fix/polish/investigate).
2. **Given** a tracked investigation item, **When** deep web research is performed, **Then** findings are recorded and incorporated into the work where applicable.

### Edge Cases
- What happens when a spec references work in a private submodule (workshop, ai_interviewing, monetization) — is it inventoried by path only, or does content cross the public/private boundary?
- Conflicting states between the SQLite DB and a forge issue during bidirectional sync resolve in favor of the database: the DB is the source of truth and forge changes are imported into it rather than overwriting it.
- What defines "fully LIVE" for each product (milosvasic.ru, job_seeker, umbrella sub-projects) — is there a per-product launch checklist?

## Requirements *(mandatory)*

### Functional Requirements
- **FR-001**: System MUST gather and consolidate every existing spec under `specs/` in the umbrella and `specs/` in each sub-project (including `job_seeker/specs/001-job-seeker-mvp` and `milosvasic.ru` specs) into a single inventory with implementation status.
- **FR-002**: System MUST gather and consolidate every workable item from `docs/workable_items.db`, `docs/workable-items/Issues.md`, and `docs/workable-items/Fixed.md` into the inventory.
- **FR-003**: System MUST gather and consolidate every continuation doc (`CONTINUATION.md` at root and in each sub-project) and every memory artifact into the inventory.
- **FR-004**: System MUST classify every inventory item as implemented, partially implemented, or not implemented, with rationale.
- **FR-005**: System MUST produce a single comprehensive specification capturing every remaining work item as a testable requirement or acceptance scenario.
- **FR-006**: System MUST ensure every implementation change reaches a main branch via an agent-created pull request that is reviewed and merged, with no direct-to-main commits bypassing review.
- **FR-007**: System MUST verify every implemented feature with deterministic, machine-produced evidence via the pre-push gates and verification scripts, with no check reporting a collapsed pass.
- **FR-008**: System MUST track every workable item in real time in the main SQLite DB (`docs/workable_items.db`), docs exports, and all configured forge issues (GitHub, GitLab, Gitea/Codeberg/m3w, GitFlic, GitVerse).
- **FR-009**: System MUST synchronize workable items bidirectionally via the Docs Chain solution so changes on any forge flow back to the SQLite DB and docs, and vice versa.
- **FR-010**: System MUST create a workable item for every issue, gap, shortcoming, or improvement spotted during inventory or implementation, classified as fix/polish/investigate.
- **FR-011**: System MUST perform deep web research for additional materials wherever possible and incorporate findings into the work.
- **FR-012**: System MUST respect the content boundary — nothing from a private submodule (workshop, ai_interviewing, monetization) may be copied into public repositories; paths may be named, content may not.
- **FR-013**: System MUST update `CONTINUATION.md` in the same commit as every non-trivial state change, per Constitution §12.10.
- **FR-014**: System MUST ensure no force-push, no `--force-with-lease`, no `+ref`, and no history rewrite occurs on any main branch (Constitution §11.4.113).
- **FR-015**: System MUST leave no work ignored, skipped, or forgotten — every inventory item must have a final disposition (implemented, explicitly deferred with reason, or out of scope with reason).

### Key Entities *(include if feature involves data)*
- **Workable Item**: A tracked unit of work with identifier, status, source (spec/workable item/continuation/memory), classification (fix/polish/investigate), and disposition.
- **Spec Inventory Entry**: A record of an existing spec with directory path, implementation status, and rationale.
- **Pull Request Record**: A record of an agent-created PR with source branch, target main branch, review status, and merge status.
- **Verification Evidence**: Machine-produced output from gates, scripts, and tests that proves a feature's state.
- **Forge Issue Mirror**: A workable item mirrored to an external issue tracker (GitHub, GitLab, Gitea/Codeberg/m3w, GitFlic, GitVerse).
- **Docs Chain Sync Record**: A record of bidirectional synchronization between SQLite DB, docs exports, and forge issues.

## Success Criteria *(mandatory)*

### Measurable Outcomes
- **SC-001**: 100% of existing specs under `specs/` (umbrella and all sub-projects) are inventoried with implementation status, with zero specs unaccounted for.
- **SC-002**: 100% of workable items in `docs/workable_items.db` and docs exports are inventoried, with zero items unaccounted for.
- **SC-003**: Every remaining work item maps to at least one testable requirement or acceptance scenario in this specification, with zero unmapped items.
- **SC-004**: 100% of implementation changes reach main branches via reviewed, agent-created pull requests, with zero direct-to-main bypasses.
- **SC-005**: Every verification gate and script reports a deterministic result (state 0, 1, or 2), with zero skips collapsed into passes and zero unrunnable checks reported as passes.
- **SC-006**: The SQLite DB, docs exports, and all connected forge issues show identical workable-item state with zero drift after synchronization.
- **SC-007**: Every spotted issue, gap, or shortcoming has a corresponding workable item record, with zero spotted items lost.
- **SC-008**: `CONTINUATION.md` is updated in the same commit as every non-trivial state change, with zero untracked state changes.
- **SC-009**: No force-push, `--force-with-lease`, `+ref`, or history rewrite occurs on any main branch, with zero violations.
- **SC-010**: No content from a private submodule appears in a public repository, with zero boundary violations.

## Assumptions
- The workable-items SQLite DB at `docs/workable_items.db` is the system of record for work tracking; during bidirectional sync, if a forge issue (GitHub, GitLab, Gitea/Codeberg/m3w, GitFlic, GitVerse) conflicts with the database, the database value wins and the forge change is imported into the database rather than overwriting it.
- The workable-items sync is currently PLAN-ONLY (dry-run) per `.workable-items-sync.yaml`; enabling live writes is a separate operator decision.
- The constitution at `.specify/memory/constitution.md` (v1.7.0) governs all work and must not be weakened or overridden.
- Private submodules (workshop, ai_interviewing, monetization) are inventoried by path and status only; their content is not copied into public repositories.
- The PR system uses agent-created pull requests reviewed before merge to main, consistent with the operator decision of 2026-11-23/24.
- Deep web research is performed where feasible but does not block implementation progress.
- "Fully LIVE" is defined per-product through the verification evidence and launch readiness, not by a single universal criterion.

## Clarifications

### Session 2026-11-29

- Q: When a workable item's state differs between the SQLite database and a forge issue (GitHub, GitLab, etc.) during bidirectional sync, which one wins? → A: The SQLite database is the source of truth; forge changes are imported into it but the DB always wins on conflict.
