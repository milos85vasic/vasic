# Requirements audit of 2026-12-27: source of the registered gaps

| | |
|---|---|
| **Document** | `docs/qa/requirements-audit-gaps-2026-12-27.md` |
| **Revision** | 1 |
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
