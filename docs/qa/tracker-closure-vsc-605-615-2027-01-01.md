# Closure evidence for VSC-605, VSC-606, VSC-607, VSC-608, VSC-609, VSC-613, VSC-615

| | |
|---|---|
| Document | `docs/qa/tracker-closure-vsc-605-615-2027-01-01.md` |
| Revision | 1 |
| Date | 2027-01-01 |
| Status | Evidence for the closure of seven items, each fixed by a merged pull request |
| Evidence class | Each fix was reproduced RED on main `7b8e4353` before the change and shown GREEN by the change's own paired proof; the pull request and merge commit are named per item. Fresh-session reruns of the gates are owed to the holders of the complete gate run and are not claimed here. |

Method: each merge commit below was read from `git log` of `origin/main` at `75c5f77f`, and each pull request state was read with `gh pr view` (all MERGED). The RED and GREEN figures are the ones recorded in the commit messages of the merged branches.

| Item | Pull request | Merge commit | RED (before) | GREEN (after) |
|---|---|---|---|---|
| VSC-605 | 277 | `fa4ee314` | only `test_cv_md.py` ran in a registered check; the vault tests (94) ran in none | `scripts/verify-career-tests.sh`, registered as `career-tests`; 94 ran, 5 skipped, rc 2 (a skip is never a pass); paired proof rc 0/1/2/2/1 for pass, fail, skip, empty, import error; `verify-check-registry.sh` 190 PASS, 0 FAIL |
| VSC-606 | 278 | `53f20a4e` | ceiling 250 MiB against a measured peak of 34.61 to 34.96 MiB over 30 runs | ceiling 64 MiB; a 30 MiB ceiling makes the test FAIL (rss 35 MiB), 64 MiB passes, the mutation child holds 64 MiB and reads above it |
| VSC-607 | 279 | `75c5f77f` | VSC-603 said 89 tests OK with the private files and 5 skipped without | 94 tests in both clones. With the private files: 89 ran and passed, 5 skipped (node/playwright). Without them: 80 ran and passed, 14 skipped: 9 for the absent private `vault.js`, 5 for node/playwright. Detail: `docs/qa/career/vault-test-skip-counts-2027-01-01.md` |
| VSC-608 | 275 | `3aab9faa` | clone without submodules: 40 false DRIFT rows, rc 1 | partial clone 0 DRIFT, 9 UNDET, rc 2; full clone 0 DRIFT, rc 0; paired proof covers uninitialised (UNDET), initialised with the script gone (DRIFT), initialised with the script present (PASS) |
| VSC-609 | 276 | `1f4fbf64` | a clean merge whose side commit updated CONTINUATION.md was reported DRIFT (reproduced on a real history) | C3 judges a merge by the commits it brought in; the paired proof block is recorded in the merged branch |
| VSC-613 | 280 | `c736ff1d` | nothing compared the two tracked CV PDFs with their sources | `scripts/verify-cv-pdfs.sh` rebuilds at the tracked `CreationDate` epoch; two rebuilds and the tracked file had the same sha256 for both PDFs (android `1074bc98f64d4626`, ai `968f17b42d692c51`); stale text is rc 1 |
| VSC-615 | 281 | `4dc8416e` | six equal requests queued 0.7 s apart started as w2 w5 w3 w6 w1 w4 in three runs; the oldest started fifth | numbered ticket queue under the ledger lock; `--prove-failure` 57 passed, 0 failed |

Limits. VSC-610, VSC-611, VSC-612 and VSC-614 are not touched. VSC-605 stays a check that answers rc 2 on a host without node/playwright, by design; that is the intended behaviour, not a pass.
