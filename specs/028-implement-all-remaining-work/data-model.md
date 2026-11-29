# Data Model — complete-all-remaining-work

**Purpose**: Define entities, fields, relationships, validation rules, and state transitions for the workable-items inventory and bidirectional sync that this feature implements.
**Source**: Feature spec Key Entities + Success Criteria (SC-001 to SC-010).
**Canonical store**: SQLite DB at `docs/workable_items.db` (system of record per §11.4.93/§11.4.95), with markdown + JSON exports under `docs/workable-items/`.

---

## Entities

### 1. Workable Item
A tracked unit of work.

| Field | Type | Constraint | Notes |
|-------|------|------------|-------|
| id | text | PRIMARY KEY; prefix keyed to sub-project (VSC/WSP/AII/MVR/VDT/… per fleet) | Three-letter sub-project prefix cross-checked against fleet from `.gitmodules` |
| status | text | NOT NULL; one of: `open`, `in_progress`, `resolved`, `deferred`, `out_of_scope` | Lifecycle state |
| source | text | NOT NULL; one of: `spec`, `workable_item`, `continuation`, `memory` | Where the item was discovered |
| source_ref | text | NOT NULL | Path or identifier within source (e.g., `specs/027/...`, `CONTINUATION.md §3`) |
| classification | text | NOT NULL; one of: `fix`, `polish`, `investigate` | FR-010 |
| disposition | text | NOT NULL; one of: `implemented`, `deferred`, `out_of_scope`; default `open`/`null` until resolved | Final outcome with rationale |
| rationale | text | | Required when status is `deferred` or `out_of_scope` |
| updated_at | text | NOT NULL; ISO-8601 UTC | Re-derived on every sync/write |

### 2. Spec Inventory Entry
A record of an existing spec with implementation status.

| Field | Type | Constraint | Notes |
|-------|------|------------|-------|
| spec_dir | text | PRIMARY KEY | Directory path under `specs/` (umbrella) or `specs/` in sub-project |
| project | text | NOT NULL | Owning project (`vasic`, `job_seeker`, `milosvasic.ru`, …) |
| status | text | NOT NULL; one of: `implemented`, `partially_implemented`, `not_implemented` | FR-004 |
| rationale | text | NOT NULL | Classification rationale |
| mapped_requirement | text | | FR-005 — requirement id this spec maps to, if any |

### 3. Pull Request Record
A record of an agent-created PR.

| Field | Type | Constraint | Notes |
|-------|------|------------|-------|
| pr_id | text | PRIMARY KEY | Forge PR identifier (e.g., GitHub PR number) |
| source_branch | text | NOT NULL | Agent feature branch |
| target_branch | text | NOT NULL; must be a `main` branch | FR-006 — no direct-to-main bypass |
| review_status | text | NOT NULL; one of: `pending`, `approved`, `changes_requested`, `rejected` | Independent review per §11.4.142 |
| merge_status | text | NOT NULL; one of: `open`, `merged`, `closed` | Fast-forward only; §11.4.113 forbids force |
| linked_requirement | text | | FR-006 — requirement this PR implements |

### 4. Verification Evidence
Machine-produced output proving a feature's state.

| Field | Type | Constraint | Notes |
|-------|------|------------|-------|
| evidence_id | text | PRIMARY KEY | |
| gate_id | text | NOT NULL | Gate id (E, 0–6) or verification script name |
| result_state | text | NOT NULL; one of: `0`, `1`, `2` | 0=pass, 1=fail, 2=could-not-determine; never collapsed |
| output_ref | text | NOT NULL | Path to command output / logs / test report |
| timestamp | text | NOT NULL; ISO-8601 UTC | |
| linked_requirement | text | | FR-007 — requirement this evidence covers |

### 5. Forge Issue Mirror
A workable item mirrored to an external issue tracker.

| Field | Type | Constraint | Notes |
|-------|------|------------|-------|
| forge | text | NOT NULL; one of: `github`, `gitlab`, `gitea`, `codeberg`, `m3w`, `gitflic`, `gitverse` | |
| owner | text | NOT NULL | Forge owner (e.g., `milos85vasic`, `milosvasic`, `vasic-digital`) |
| repo | text | NOT NULL | Forge repository |
| issue_number | text | NOT NULL | Forge issue identifier |
| workable_item_id | text | NOT NULL; references Workable Item.id | |
| last_synced | text | NOT NULL; ISO-8601 UTC | |
| sync_direction | text | NOT NULL; one of: `outbound`, `inbound`, `bidirectional` | |

### 6. Docs Chain Sync Record
A record of bidirectional synchronization.

| Field | Type | Constraint | Notes |
|-------|------|------------|-------|
| sync_id | text | PRIMARY KEY | |
| started_at | text | NOT NULL; ISO-8601 UTC | |
| completed_at | text | | |
| state | text | NOT NULL; one of: `running`, `completed`, `failed` | |
| items_synced | integer | NOT NULL; default 0 | |
| drift_detected | integer | NOT NULL; default 0 | Count of conflicting rows resolved |
| resolution | text | NOT NULL; default `db_wins` | Conflict resolution: DB is source of truth |

---

## Relationships

- Workable Item 1→N Forge Issue Mirror (one item may be mirrored to multiple forges)
- Workable Item 1→N Verification Evidence (one item may have multiple evidence records)
- Pull Request Record 1→1 linked_requirement (optional; a PR implements one requirement)
- Spec Inventory Entry 1→1 mapped_requirement (optional)
- Docs Chain Sync Record is standalone (audit log of sync runs)

---

## Validation Rules

- **FR-012 / SC-010**: No Workable Item may carry content from a private submodule (`workshop`, `ai_interviewing`, `monetization`). Only paths and status may be recorded; content is excluded.
- **FR-006 / SC-004**: Pull Request Record `target_branch` must be a `main` branch; `merge_status` must use fast-forward only; no force-push.
- **FR-009 / SC-006**: On sync conflict between SQLite DB and a forge issue, the DB value wins (resolution = `db_wins`); forge change is imported into the DB.
- **Honest Instruments**: Verification Evidence `result_state` must be `0`, `1`, or `2`; state `2` (could-not-determine) is never collapsed into `0` or `1`.
- **§12.10**: Every non-trivial state change to any entity must be accompanied by a `CONTINUATION.md` update in the same commit.

---

## State Transitions

### Workable Item lifecycle
```
open → in_progress → resolved   (normal resolution)
open → deferred                 (operator defers with rationale)
open → out_of_scope             (operator excludes with rationale)
in_progress → open              (reopened if blocked)
resolved → open                 (regression / re-open)
```

### Pull Request Record lifecycle
```
open → approved → merged        (fast-forward to main)
open → changes_requested → open (rework)
open → rejected                 (not merged; feedback recorded)
```

### Verification Evidence
No transitions — append-only record per gate run.

---

## Notes

- The workable-items Go tool (`_tools/workable-items`, binary `workable-items-vsc`) already implements schema creation, add/update/close/export/validate at `docs/workable_items.db`. This data model aligns with its schema and adds the sub-project multi-key roster, backfill ingestors, and integrity validator the umbrella needs.
- Three-valued exit codes (0/1/2) are used throughout; 2 is never a pass.
