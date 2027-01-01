# Vault test counts and skip reasons, measured 2027-01-01

| | |
|---|---|
| Document | `docs/qa/career/vault-test-skip-counts-2027-01-01.md` |
| Revision | 1 |
| Date | 2027-01-01 |
| Status | Evidence for VSC-607 (corrects the counts written in VSC-603) |
| Rule | Counts below are from runs of `bash scripts/verify-career-tests.sh` (VSC-605) on main `7b8e4353f3a6` with this tree's branch script; nothing is estimated. |

Command (both runs): `python3 -I -m unittest discover -s _tools/career -p 'test_vault*.py' -t . -v`, read by `scripts/verify-career-tests.sh`.

| Clone | Ran | Skipped | Skip reasons (count) |
|---|---|---|---|
| all submodules initialised (private console files present) | 94 | 5 | 5 × node/playwright missing (4 throttle browser, 1 browser) |
| no submodule initialised (private files absent) | 94 | 14 | 9 × `node or assets/js/vault.js` absent (7 cross-language fuzz, 1 cross-language proof, 1 other); 5 × node/playwright missing |

What this corrects. VSC-603 said `Ran 89 tests OK with the private files, 5 skipped ... without them`. The measured numbers are 94 tests in both clones: 89 ran and passed, 5 skipped for node/playwright, with the private files; 80 ran and passed, 14 skipped, without them. The "5 skipped" were the node/playwright skips, not the private-file skips; the private-file skips are 9.

Limit. The host used for both runs has no node/playwright for these tests, so the 5 node/playwright skips are host facts; on a host with them the counts would differ. The verdict of the check on both clones is rc 2 (could not determine), by design: a skipped test is never a pass.
