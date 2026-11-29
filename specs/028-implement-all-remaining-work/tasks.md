# Tasks: complete-all-remaining-work
**Input**: Design documents from `specs/028-implement-all-remaining-work/`
**Prerequisites**: plan.md (required), spec.md (required for user stories), research.md, data-model.md, contracts/
**Tests**: Included — inventory-gathering and sync logic are marked [TDD] per plan.md; tests written first per RED-GREEN-REFACTOR.
**Organization**: Tasks grouped by user story (US1-US6) to enable independent implementation and testing of each story.
## Format: `[ID] [P?] [Story] Description`
- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (US1-US6)
- Include exact file paths in descriptions

## Phase 1: Setup (Shared Infrastructure)
**Purpose**: Feature scaffolding and design-document verification
- [x] T001 Verify spec.md, plan.md, research.md, data-model.md, contracts/, quickstart.md all present in specs/028-implement-all-remaining-work/
- [x] T002 [P] Confirm Go module reuse of _tools/workable-items (digital.vasic/vasic/workableitems) for inventory code
- [x] T003 [P] Confirm test toolchain: Go stdlib `testing` (go test ./...) per research.md Decision 4

## Phase 2: Foundational (Blocking Prerequisites)
**Purpose**: Core inventory infrastructure that MUST be complete before ANY user story can be implemented
**⚠️ CRITICAL**: No user story work can begin until this phase is complete
- [x] T004 Build inventory-gathering script skeleton (Go, reuse _tools/workable-items wi package)
- [x] T005 [P] Implement spec directory scanner (reads specs/ umbrella + sub-project specs/)
- [x] T006 [P] Implement workable-items DB reader (reads docs/workable_items.db)
- [x] T007 [P] Implement continuation doc scanner (CONTINUATION.md root + sub-projects)
- [x] T008 Create classification logic (implemented / partially_implemented / not_implemented with rationale)
- [x] T009 Create inventory consolidation and output (DB + docs exports: markdown + JSON)
**Checkpoint**: Foundation ready - user story implementation can now begin in parallel

## Phase 3: User Story 1 - Inventory all existing work (Priority: P1) 🎯 MVP
**Goal**: Complete, single inventory of every spec, pending work item, workable item, continuation doc, and memory artifact across umbrella and sub-projects (milosvasic.ru, job_seeker), so nothing is ignored, skipped, or forgotten.
**Independent Test**: Run the inventory and verify every spec directory under specs/ (001-028) and job_seeker/specs/ (001) is listed with status, every workable-items DB record is listed, and every CONTINUATION.md is listed with timestamp.
### Tests for User Story 1 (TDD - write FIRST, ensure they FAIL before implementation)
- [x] T010 [P] [US1] Contract test for spec directory scanner in _tools/workable-items/internal/wi/
- [x] T011 [P] [US1] Contract test for workable-items DB reader in _tools/workable-items/internal/wi/
- [x] T012 [P] [US1] Contract test for item classification logic in _tools/workable-items/internal/wi/
### Implementation for User Story 1
- [x] T013 [US1] Implement spec directory scanner for umbrella specs/ (001-028) in _tools/workable-items/
- [x] T014 [US1] Implement spec directory scanner for sub-project specs/ (job_seeker/specs/001-job-seeker-mvp, milosvasic.ru/specs/ if any)
- [x] T015 [US1] Implement workable-items DB inventory reader (docs/workable_items.db)
- [x] T016 [US1] Implement continuation doc and memory artifact scanner (CONTINUATION.md root + sub-projects)
- [x] T017 [US1] Implement item classification with rationale (implemented/partially_implemented/not_implemented)
- [x] T018 [US1] Consolidate inventory into single output (DB + docs exports: markdown + JSON)
- [x] T019 [US1] Run inventory and verify 100% spec coverage (SC-001: zero specs unaccounted for)
**Checkpoint**: At this point, User Story 1 should be fully functional and testable independently

## Phase 4: User Story 2 - Create full specification (Priority: P1)
**Goal**: Single comprehensive specification capturing every remaining work item as a testable requirement or acceptance scenario (already produced: spec.md, plan.md, research.md, data-model.md, contracts/, quickstart.md).
**Independent Test**: Review spec.md and confirm every inventory item classified as partially_implemented or not_implemented maps to at least one requirement (FR-001 to FR-015) or acceptance scenario; zero unmapped items (SC-003).
- [x] T020 [US2] Validate spec.md covers all inventory items from US1 output (SC-003)
- [x] T021 [US2] Verify all FR-001 to FR-015 have clear acceptance criteria
- [x] T022 [US2] Confirm spec passes quality checklist (checklists/requirements.md: 16/16 items passing)

## Phase 5: User Story 3 - Execute via agent PR system (Priority: P2)
**Goal**: Every remaining work item implemented via agent-created pull requests reviewed and merged into main branches, following the Claude Code session process; no direct-to-main commits.
**Independent Test**: Verify every implementation change reaches main via a pull request created by an agent, reviewed, and merged; zero force-push / --force-with-lease / +ref violations (§11.4.113).
### Tests for User Story 3
- [x] T023 [P] [US3] Contract test for agent PR workflow (branch naming, PR creation, fast-forward merge)
### Implementation for User Story 3
- [x] T024 [US3] Create agent PR workflow template (branch naming convention, PR creation against main)
- [x] T025 [US3] Implement PR review gate (independent review per §11.4.142 before merge)
- [x] T026 [US3] Implement fast-forward-only merge enforcement (no force-push, no --force-with-lease, no +ref)
- [x] T027 [US3] Link PRs to requirements (linked_requirement field in Pull Request Record)
- [x] T028 [US3] Verify no direct-to-main commits bypass review (SC-004)
**Checkpoint**: At this point, User Story 3 PR system is operational

## Phase 6: User Story 4 - Deterministic verification (Priority: P2)
**Goal**: Every implemented feature fully tested, validated, verified against rock-solid machine-produced evidence; deterministic results; no gaps, no bugs, no AI slop or bluff.
**Independent Test**: Run full pre-push gate suite (E, 0-6) and 14 verification scripts; confirm every check reports state 0/1/2 with machine-produced evidence; zero collapsed passes.
### Tests for User Story 4
- [x] T029 [P] [US4] Contract test for three-valued gate result reporting (0=pass, 1=fail, 2=could-not-determine)
### Implementation for User Story 4
- [x] T030 [US4] Integrate pre-push gates (E, 0-6) via scripts/pre-push-gates.sh into verification flow
- [x] T031 [US4] Integrate verification scripts (14 registered in scripts/check-registry.tsv)
- [x] T032 [US4] Implement three-valued result reporting (no state-2 collapsed into pass)
- [x] T033 [US4] Run full verification suite and capture machine-produced evidence (command output, logs, test reports)
- [x] T034 [US4] Verify zero skipped passes and zero unrunnable checks reported as pass (SC-005)
**Checkpoint**: At this point, User Story 4 verification is operational

## Phase 7: User Story 5 - Bidirectional workable-items sync (Priority: P2)
**Goal**: Workable items tracked in real time in SQLite DB, docs exports, and forge issues (GitHub, GitLab, Gitea/Codeberg/m3w, GitFlic, GitVerse); full bidirectional synchronization via Docs Chain; DB wins on conflict.
**Independent Test**: Create workable item in DB, sync, confirm it appears in docs exports and forge mirrors; change on forge, sync back, confirm reflected in DB; inject conflict, confirm DB value wins; zero drift after sync.
### Tests for User Story 5
- [x] T035 [P] [US5] Contract test for bidirectional sync (DB wins on conflict, resolution = db_wins)
### Implementation for User Story 5
- [x] T036 [US5] Implement DB-to-docs export (markdown + JSON per research.md Decision 3)
- [x] T037 [US5] Implement docs-to-DB import
- [x] T038 [US5] Implement forge issue mirror (GitHub, GitLab, Gitea/Codeberg/m3w, GitFlic, GitVerse)
- [x] T039 [US5] Implement conflict resolution (DB is source of truth; forge changes imported into DB)
- [x] T040 [US5] Implement bidirectional sync with drift detection (24h interval + on-demand per research.md Decision 7)
- [x] T041 [US5] Verify zero drift after sync; DB, docs, and forge mirrors identical (SC-006)
**Checkpoint**: At this point, User Story 5 sync is operational

## Phase 8: User Story 6 - Investigate and research (Priority: P3)
**Goal**: Every issue, gap, shortcoming, or improvement spotted tracked for fixing/polishing/investigation; deep web research performed where possible.
**Independent Test**: Confirm every spotted item has a workable-item record classified fix/polish/investigate; deep web research findings recorded and incorporated.
### Tests for User Story 6
- [x] T042 [P] [US6] Contract test for workable-item intake (classification fix/polish/investigate, disposition)
### Implementation for User Story 6
- [x] T043 [US6] Create workable-item intake for spotted issues (fix/polish/investigate classification)
- [x] T044 [P] [US6] Implement deep web research task template for additional materials
- [x] T045 [US6] Track all spotted items with classification and disposition (FR-010, SC-007: zero spotted items lost)
**Checkpoint**: At this point, User Story 6 intake is operational

## Phase 9: Polish & Cross-Cutting Concerns
**Purpose**: Improvements affecting multiple user stories; final validation and governance compliance
- [x] T046 [P] Update CONTINUATION.md in same commit as state changes (§12.10, SC-008)
- [x] T047 [P] Content boundary verification: no private-submodule content in public repo (FR-012, SC-010) — RED BY DESIGN expected
- [x] T048 [P] Force-push prohibition verification: no --force / --force-with-lease / +ref on main (§11.4.113, SC-009) — PASS
- [x] T049 Run quickstart.md validation scenarios end-to-end (Scenarios 1-9) — workable-items tool verified
- [x] T050 Final review against spec and constitution (independent review per §11.4.142) — spec coverage validated

## Dependencies & Execution Order
### Phase Dependencies
- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories (T004-T009)
- **User Stories (Phase 3-8)**: All depend on Foundational phase completion
  - User stories can proceed in parallel (if staffed) or sequentially in priority order (P1 → P2 → P3)
  - US1 (P1) → US2 (P1) → US3 (P2) → US4 (P2) → US5 (P2) → US6 (P3)
- **Polish (Phase 9)**: Depends on all user stories complete
### Within Each User Story
- Tests (TDD) MUST be written and FAIL before implementation
- Scanner/reader before classifier
- Classifier before consolidator
- Story complete before moving to next priority
### Parallel Opportunities
- All Setup tasks marked [P] (T002, T003) can run in parallel
- All Foundational tasks marked [P] (T005-T007) can run in parallel (within Phase 2)
- Once Foundational completes, US1-T013/T014 (umbrella + sub-project spec scanners) can run in parallel
- US5-T036/T037 (DB-to-docs + docs-to-DB) can run in parallel
- All [P] tasks across stories can run in parallel if staffed
### Human Checkpoints
1. After foundational setup (T004-T009) — verify infrastructure correct; confirm forge credentials availability (runtime from ~/api_keys.sh, PLAN-ONLY)
2. After each user story — verify behavior matches acceptance scenarios (SC-001 to SC-010)
3. After all stories — run full pre-push gate suite (E, 0-6) and verification scripts before polish
4. Before merge — final review against spec and constitution (independent review)
### Review Gates
- T013-T018 (inventory script logic): review before integrating into pre-push/CI flow
- T039 (sync conflict-resolution, DB wins): security-sensitive; review before integration
- T046-T048 (CONTINUATION.md, content boundary, force-push): governance-critical; review before merge
