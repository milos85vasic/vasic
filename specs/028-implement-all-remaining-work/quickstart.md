# Quickstart Validation Guide — complete-all-remaining-work

**Purpose**: Document runnable validation scenarios that prove this feature works end-to-end. This is a validation/run guide; implementation details belong in `tasks.md` and the implementation phase.
**References**: See `data-model.md` for entity schemas; see `contracts/README.md` for the no-external-contracts decision.

---

## Prerequisites

- Repository root: `/home/milosvasic/Projects/vasic`
- Toolchains measured on this host: Go 1.26.0, Node 26.8.1, system Python 3.14.4, ffmpeg 8.0.1, podman
- Constitution v1.7.0 at `.specify/memory/constitution.md`
- Workable-items tool built: `_tools/workable-items/workable-items-vsc` (binary present)
- `scripts/pre-push-gates.sh` installed (`bash scripts/pre-push-gates.sh --install`)

---

## Validation Scenario 1 — Inventory existing specs (FR-001, SC-001)

**Goal**: Every spec directory under `specs/` (umbrella) and `specs/` in sub-projects (e.g., `job_seeker/specs/`) is listed with implementation status.

**Commands**:
1. `ls specs/` — umbrella spec directories (expect 001–028 present)
2. `ls job_seeker/specs/` — sub-project spec directories (expect 001-job-seeker-mvp present)
3. `ls milosvasic.ru/specs/` — sub-project spec directories (expect none, documented)
4. Review `specs/028-implement-all-remaining-work/spec.md` — inventory covers all listed directories

**Expected outcome**: All spec directories accounted for with status (implemented / partially_implemented / not_implemented) and rationale. Zero specs unaccounted for.

---

## Validation Scenario 2 — Inventory workable items (FR-002, SC-002)

**Goal**: Every workable item in `docs/workable_items.db` and docs exports is listed.

**Commands**:
1. `_tools/workable-items/workable-items-vsc report --db docs/workable_items.db --by-status`
2. `wc -l docs/workable-items/Issues.md docs/workable-items/Fixed.md`
3. Cross-check DB rows against docs export rows

**Expected outcome**: DB count matches docs export count; every item classified with source and rationale. Zero items unaccounted for.

---

## Validation Scenario 3 — Inventory continuation docs and memory artifacts (FR-003, SC-003)

**Goal**: Every `CONTINUATION.md` (root + sub-projects) and memory artifact is listed.

**Commands**:
1. `ls CONTINUATION.md job_seeker/CONTINUATION.md milosvasic.ru/CONTINUATION.md` (and sub-project variants)
2. `git log --reverse --format=%cs -- .specify/memory/constitution.md` — re-derive ratification date (expect 2026-08-26)
3. Review `specs/028-implement-all-remaining-work/spec.md` — inventory covers all listed docs

**Expected outcome**: All continuation docs accounted for with last-updated timestamps. Zero docs unaccounted for.

---

## Validation Scenario 4 — Every remaining work item maps to a requirement (FR-005, SC-003)

**Goal**: Each inventory item classified as partially_implemented or not_implemented maps to at least one requirement or acceptance scenario in the spec.

**Commands**:
1. Open `specs/028-implement-all-remaining-work/spec.md`
2. Verify FR-001 to FR-015 collectively cover inventory, execution, verification, tracking, sync, boundary, CONTINUATION.md, no-force-push, no-forgotten-work.

**Expected outcome**: Every remaining work item maps to a requirement. Zero unmapped items.

---

## Validation Scenario 5 — PR-based delivery (FR-006, SC-004)

**Goal**: Every implementation change reaches a main branch via an agent-created, reviewed, merged PR; no direct-to-main bypass.

**Commands**:
1. Confirm branch naming: `git branch --show-current` (expect `028-implement-all-remaining-work`)
2. Confirm no `git push --force` / `--force-with-lease` in history (constitution §11.4.113)
3. Review merged PRs against `main` — each references a linked requirement

**Expected outcome**: All changes via reviewed PRs merged fast-forward to main. Zero force-push violations.

---

## Validation Scenario 6 — Deterministic verification evidence (FR-007, SC-005)

**Goal**: Every gate/script reports state 0/1/2; no collapsed passes.

**Commands**:
1. `bash scripts/pre-push-gates.sh` — full gate suite (E, 0–6)
2. `bash scripts/verify-governance-cascade.sh` — C1..C9
3. `bash scripts/verify-content-boundary.sh` — RED BY DESIGN expected

**Expected outcome**: Each check reports state 0 (pass), 1 (fail), or 2 (could-not-determine). No skip collapsed into pass. No unrunnable check reported as pass.

---

## Validation Scenario 7 — Workable-item bidirectional sync (FR-008, FR-009, SC-006)

**Goal**: SQLite DB, docs exports, and forge issues show identical state after sync; DB wins on conflict.

**Commands**:
1. `_tools/workable-items/workable-items-vsc sync db-to-md` (export DB → docs)
2. `_tools/workable-items/workable-items-vsc export --formats` (markdown + JSON)
3. Compare `docs/workable_items.db` rows to `docs/workable-items/Issues.md` rows
4. Inject a conflicting forge issue state; re-sync; confirm DB value wins (resolution = `db_wins`)

**Expected outcome**: DB, docs, and forge mirrors identical after sync; zero drift. On conflict, DB value preserved.

---

## Validation Scenario 8 — Content boundary (FR-012, SC-010)

**Goal**: No content from private submodules (workshop, ai_interviewing, monetization) enters public repositories.

**Commands**:
1. `bash scripts/verify-content-boundary.sh` — RED BY DESIGN expected (rows for operator review)
2. `grep -R` private content paths in public files (expect no verbatim private content)

**Expected outcome**: Private paths named but no private content copied. Zero boundary violations.

---

## Validation Scenario 9 — CONTINUATION.md sync (FR-013, SC-008)

**Goal**: `CONTINUATION.md` updated in same commit as every non-trivial state change (§12.10).

**Commands**:
1. `bash scripts/continuation-check.sh`
2. Verify `Last-Updated`, `Synced-Commit`, `Authority-Root` fields present at top of `CONTINUATION.md`

**Expected outcome**: Check passes; CONTINUATION.md current. Zero untracked state changes.

---

## Run the full suite

```bash
bash scripts/pre-push-gates.sh
```

**Exit codes**: 0 = all gates pass; 1 = real finding; 2 = could-not-determine (never a pass). `PREPUSH_STRICT=1` converts skips to failures for release use.
