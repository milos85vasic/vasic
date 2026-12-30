# Tracker follow-ups of 2026-12-29: what was measured

| Field | Value |
|---|---|
| Revision | 4 |
| Created | 2026-12-29 |
| Base | umbrella main `daaa0023`, merged into this branch; fresh clone with its 27 submodules. Rows that do not name a commit were measured for revision 1 on main `037caa95` |
| Status of this document | Record of what was measured. It proves no closure. |

"Reported" means it was taken from the named source and not run again.

| Item | Basis |
|---|---|
| VSC-593, VSC-475 | measured on scratch copies of the database, output below |
| VSC-594 | measured for revision 3: pull request 255 is merged as `6bbaebe27963` (2026-12-29T21:34:56Z); the four proof modes before and after it, each with a relative and an absolute TMPDIR. Closed with [`vsc-594-relative-tmpdir-2026-12-29.md`](vsc-594-relative-tmpdir-2026-12-29.md) |
| VSC-595, VSC-577 | measured for revision 3, 2026-12-29 at 18:04 UTC: site pull request 39 is merged (`958a87618018`, 17:36:12 UTC), its `pages.yml` run succeeded, the live footer shows v2.1.7, the live AI Engineer PDF has the longer title and differs from the umbrella copy, and at 20:16 UTC: site pull request 40 is merged (`3f908be79556`, 20:11:26 UTC), its `pages.yml` run succeeded, `VERSIONS.md` on site main has the release row, the footer of the en, ru, de and sr home pages shows v2.1.7 and links to the release (200), an unknown path gives the 404 page, `/docs/`, `/CHANGELOG.md`, `/VERSIONS.md` and `/VERSION` answer 404, the sitemap has 705 addresses. VSC-577 is closed with [`vsc-577-live-cv-title-2026-12-29.md`](vsc-577-live-cv-title-2026-12-29.md). Reported by the site agent: the crawl of 705 of 705 pages, no dead link among 749 targets, PDFs identical to the repository; and the prepared umbrella pull request for the pin. Measured for revision 1: the tag on three remotes |
| VSC-596 | measured: the ratchet gate exits 1, `CLASS_KINDS_MISSING`; `scripts/pre-push-gates.sh` does not name the sweep |
| VSC-575 | measured: pull request 254 is merged as `191138f3` (2026-12-29T15:24:46Z); the sweep on a clean checkout of `191138f3` exits 0, output below. Reported: the red run on `81f3d0b1`, from the text of pull request 254 |
| CON-002, VSC-448 | measured for revision 4, 2026-12-30 at 10:03 UTC: pull request 257 is merged (`daaa0023d072`), the gitlink is `ac64696d2665`; GitHub compare gives constitution main `49f577a13631`, 3 ahead and 0 behind, with the same `Constitution.md` blob and the same 29 nested pins. GitHub compare for each of the 29: six lag (MVT 3, claude_toolkit 3, containers 59, open_design 29, verfix 6, verify 35), none has diverged, 23 are current. The accepted lines are from amendments 2 and 3 of the baseline decision record |
| VSC-571 | measured: `scripts/verify-governance-cascade.sh` exits 1, 10 PASS, 2 FAIL |
| VSC-572 | 979 in 245 is from amendment 1 of the baseline decision record, 996 in 252 from amendment 3 |
| VSC-569 | measured: `verify_unmerged_have_prs.sh --gh milos85vasic/vasic` exits 1, no-pr=7; `git cherry origin/main` for each of the seven |
| VSC-576 | measured: process list and the two user service units |
| VSC-597 | measured on a scratch copy of the database, output below |

## VSC-597: update --severity and the stored body

    $ workable-items update --id VSC-596 --db <copy> --severity low
    $ workable-items sync db-to-md --db <copy> ...
    $ workable-items diff --db <copy> ...
    ~ VSC-596 body differs (md=813 bytes db=816 bytes)      (exit 1)
    $ workable-items repair-bodies --db <copy>, then sync db-to-md, then diff
    diff: DB and Markdown are in sync

## VSC-575: the sweep on main 191138f3

    $ bash scripts/audit/zero_findings_sweep.sh      (exit 0; class lines with a finding, danger-zones and TOTAL)
    commit    : 191138f3
    ✅ within ceiling    class=gaps                     live=6 <= ceiling=6
    ✅ within ceiling    class=danger-zones             live=0 <= ceiling=0
    ✅ within ceiling    class=skipped-tests            live=1 <= ceiling=1
    ✅ within ceiling    class=TOTAL                    live=7 <= ceiling=7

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
