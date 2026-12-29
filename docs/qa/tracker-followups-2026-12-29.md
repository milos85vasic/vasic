# Tracker follow-ups of 2026-12-29: what was measured

| Field | Value |
|---|---|
| Revision | 1 |
| Created | 2026-12-29 |
| Base | umbrella main `037caa95`, fresh clone with its 27 submodules |
| Status of this document | Record of what was measured. It proves no closure. |

"Reported" means it was taken from the named source and not run again.

| Item | Basis |
|---|---|
| VSC-593, VSC-475 | measured on scratch copies of the database, output below |
| VSC-594 | measured: `--prove-args` and `--prove-deploy-scope`, each with a relative and an absolute TMPDIR: exit 1 and exit 0 |
| VSC-595, VSC-577 | measured: `git ls-remote --tags` on three remotes, GitHub release and pull request 39, footer and AI Engineer PDF of the live site, checksum of the umbrella copy. The operator approval and the refused merge are reported by the conductor |
| VSC-596 | measured: the ratchet gate exits 1, `CLASS_KINDS_MISSING`; `scripts/pre-push-gates.sh` does not name the sweep |
| VSC-575 | reported: text of pull request 254; the sweep was not run again |
| CON-002, VSC-448 | measured: GitHub compare for the constitution; for each of its 29 nested pins, `git ls-remote` and GitHub compare |
| VSC-571 | measured: `scripts/verify-governance-cascade.sh` exits 1, 10 PASS, 2 FAIL |
| VSC-572 | 979 in 245 is from amendment 1 of the baseline decision record |
| VSC-569 | measured: `verify_unmerged_have_prs.sh --gh milos85vasic/vasic` exits 1, no-pr=7; `git cherry origin/main` for each of the seven |
| VSC-576 | measured: process list and the two user service units |

## VSC-593: two items under one id

    $ workable-items add Task low --db <database before 5d1cef8d> --id VSC-475 ...
    add: created VSC-475 (Task, status=Queued) in Issues
    $ workable-items add Task low --db <the same> --prefix VSC ...
    add: created VSC-478 (Task, status=Queued) in Issues
    $ workable-items add Task low --db <main> --id VSC-592 ...
    add: item VSC-592 already exists in Issues
    $ workable-items close VSC-475 --db <main> --status obsolete ...
    close: item VSC-475 already present in Fixed

## Already registered, no new item

- Follow-ups of PR 249: VSC-572, VSC-573, VSC-574. The two stale registry hashes were fixed by PR 252.
- Short CV entries for Enreach, Deploy Inc. and Gelato: VSC-580. The address that answers 404: VSC-578 (read again, still 404).
- Questions for the operator that are already phrased as such, unchanged: VSC-570 and VSC-581.
