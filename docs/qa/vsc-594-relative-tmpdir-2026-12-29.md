# VSC-594 closure: the deploy proofs work with a relative TMPDIR

| Field | Value |
|---|---|
| Revision | 1 |
| Date | 2026-12-29 |
| Item | VSC-594, Roadmap item VSC-436 |
| Merged | pull request 255, merge commit `6bbaebe27963`, 2026-12-29T21:34:56Z; independent review GO in round 1 |

Every proof mode was run on a clean checkout before the fix (`037caa95`) and of the merge (`6bbaebe2`), with
`TMPDIR=relT` (relative) and with an absolute folder: `bash _tools/deploy-langs.sh --prove-<mode>`.

| Mode | before, relative | before, absolute | merge, relative | merge, absolute |
|---|---|---|---|---|
| `--prove-args` | exit 1 | exit 0 | exit 0 | exit 0 |
| `--prove-deploy-scope` | exit 1 | exit 0 | exit 0 | exit 0 |
| `--prove-build-fatality` | exit 0 | exit 0 | exit 0 | exit 0 |
| `--prove-buildyear` | exit 0 | exit 0 | exit 0 | exit 0 |

Last lines of the two failing runs, and of the same runs on the merge:

    ❌ args §1.1 PROOF: FAIL — 9 of 23 assertion(s) did not hold.
    ❌ deploy-scope §1.1 PROOF: FAIL — 3 of 34 assertion(s) did not hold.
    ✅ args §1.1 MUTATION PROOF: PASS — 26 assertions incl. mutants M9, M9b, M9c, M10, M10b, M19.
    ✅ deploy-scope §1.1 MUTATION PROOF: PASS — 34 assertions incl. mutants M7, M8, M11-M18.

`--prove-args` guards the fix with T1, T2 and M19. The reviewer of pull request 255 reports that each of four own
mutations of the fix makes it end with exit 1 or 2. It now takes 15 to 19 seconds here, against about 5 before.
