# Requirements audit of 2026-12-27: source of the registered gaps

| | |
|---|---|
| **Document** | `docs/qa/requirements-audit-gaps-2026-12-27.md` |
| **Revision** | 4 |
| **Created** | 2026-12-27 |
| **Status of this document** | Provenance record cited by `item_provenance` for the items below. It proves no closure. |

The audit compared the operator's requirements with the released products and the tracker. Its working files are kept
outside this repository, so the ids `MV-`, `JS-`, `PR-` (requirement checks) and `MG-` (gaps) resolve only there. The requirement,
the proving command and the owner are in the description of each item.

"Re-measured" means that the check was run again on 2026-12-27, on umbrella main `eae56731` or live, when the item was
registered. "Audit only" means that the statement was taken from the audit.

| Item | Audit ids | Basis |
|---|---|---|
| VSC-527 | MV-012, MG-010 | re-measured: profile.yaml ends the position at 2024-12 |
| VSC-528 | MV-013 | re-measured: the position is absent from profile.yaml; the check lists its name as forbidden |
| VSC-529 | MV-015, MG-012 | re-measured: the EN and DE files answer HTTP 200 |
| VSC-530 | MV-016 | re-measured: the files are tracked on the site main branch |
| VSC-531 | MV-017, MG-014 | re-measured: /cover-letter/ answers HTTP 404 |
| VSC-532 | MV-024, MG-011 | audit only, not re-measured |
| VSC-533 | MV-037, MG-017 | audit only, not re-measured |
| VSC-534 | MV-038, MG-018 | audit only, not re-measured |
| VSC-535 | MV-039, MG-019 | audit only, not re-measured |
| VSC-536 | MV-041, MG-021 | re-measured: no matching pull request found |
| VSC-537 | MV-047, and MV-049 for the manual QA under VSC-511 | re-measured: check_positions.py is absent |
| VSC-538 | MV-048 | re-measured: career.py locales reports problems for de |
| VSC-539 | MV-051 | re-measured: the grep of the item finds glued lines |
| VSC-540 | new-gaps list of the status report | re-measured: both notations found by grep |
| VSC-541 | PR-001, MG-064 | audit only, not re-measured |
| VSC-542 | MG-089 (D-074) | audit only, not re-measured |
| CON-002 (existing item) | PR-002, MG-065 | re-measured: gitlink and upstream main differ |
| VSC-543 | PR-003, MG-065 | audit only, not re-measured |
| VSC-544 | PR-010, MG-070 | re-measured: the query of the item does not return zero |
| VSC-545 | PR-016, MG-075 | re-measured: the directory listing is not empty |
| VSC-546 | PR-018, MG-076 | audit only, not re-measured |
| VSC-547 | PR-020, MG-078 | audit only, not re-measured |
| VSC-548 | PR-021, MG-078 | audit only, not re-measured |
| VSC-549 | PR-023, MG-080 | audit only, not re-measured |
| VSC-550 | PR-024, MG-081, MG-082, MG-083 | audit only, not re-measured |
| VSC-551 | PR-025, MG-084 | audit only, not re-measured |
| VSC-552 | PR-028, MG-087 | audit only, not re-measured |
| VSC-553 | JS-019, MG-067 | audit only, not re-measured |
| VSC-554 | PR-040 | re-measured: both flags read true in both repositories |
| VSC-555 | PR-046 | re-measured: verify-check-registry.sh exits 1 with FACT DRIFT |
| VSC-556 | PR-047, MV-002, MV-021 | audit only, not re-measured |
| VSC-557 | PR-030 to PR-035, MG-090, MG-091, MG-092, MG-093, MG-094, MG-095 | audit only, not re-measured |
| VSC-558 | PR-019, MG-077 | audit only, not re-measured |

The other open part of MG-089, D-100 (the TestF011Security timeout), belongs to job_seeker and is prepared there as JSK-204.

A first draft used the id VSC-542 for the constitution pin. That duplicated CON-002 (canon 11.4.214) and was never on main, so
CON-002 was updated and VSC-542 now holds the D-074 item. No other id changed and the sequence has no gap.
