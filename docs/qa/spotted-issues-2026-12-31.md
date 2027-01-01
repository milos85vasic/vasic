# Spotted issues registered 2026-12-31 (VSC-605 .. VSC-615): evidence state

| | |
|---|---|
| Document | `docs/qa/spotted-issues-2026-12-31.md` |
| Revision | 2 (review correction: VSC-615 line range and state) |
| Date | 2027-01-01 |
| Status | Evidence for eleven tracker items; read at main `5b8d8c7b5a8c`, in a fresh clone with no submodule checked out |
| Rule | States are recorded as found (§11.4.294). No fix is proposed here. |

## VSC-605 (the career test suite is in no gate)
State: REPRODUCED. `git grep -nE 'test_vault|test_cv_followups|discover -s|_tools/career/test' -- scripts Makefile` returns one hit, `scripts/verify-cv-positions.sh:28`, which runs `test_cv_md.py` only. The other test files under `_tools/career` run in no registered gate.
Measured run that a gate would do (fresh clone, private files absent): `python3 -I -m unittest discover -s _tools/career -p 'test_vault*.py' -t .` prints `Ran 94 tests in 33.835s` and `OK (skipped=14)`.

## VSC-606 (memory ceiling of the 300-slot vault test is loose)
State: REPRODUCED. `_tools/career/test_vault_stress.py` line 35: `CEILING_RSS_300_SLOTS = 250 * MIB`. The run above printed `300 slots rss=35MiB (ceiling 250)`. One measurement only; the spread between runs is INVESTIGATION-NEEDED before any new number is chosen.

## VSC-607 (VSC-603 text gives wrong counts)
State: REPRODUCED. The description of VSC-603 says `Ran 89 tests OK with the private files, 5 skipped ... without them`. The run above, without the private files, reports 94 tests and 14 skipped. How many of the 14 are caused by the missing private files (the rest come from other `skipUnless` conditions such as node, Playwright libraries, `/proc`) is UNCONFIRMED; the skip reasons were not listed.

## VSC-608 (continuation-check.sh reports DRIFT in a partially initialised clone)
State: REPRODUCED.
```
$ bash scripts/continuation-check.sh      (fresh clone: workshop/ is an empty directory)
DRIFT  [C5] named entry point 'workshop/scripts/setup.sh' does not exist (its parent 'workshop/' does) ...   (40 DRIFT rows in all)
UNDET  [C8] submodule milosvasic.ru is not initialised ...
6 PASS · 40 DRIFT · 3 UNDET · 18 NOTE            rc=1
```
ROOT-CAUSE KNOWN: `scripts/continuation-check.sh` lines 460-466 decide on the existence of the parent directory only; an uninitialised submodule is an empty directory that exists. C8 (lines 587, 597) and C2 already classify the same situation as UNDET.

## VSC-609 (C3 lists merge commits)
State: REPRODUCED on a throwaway repository (host fixture). Branch `pb` changed README.md, branch `pa` changed README.md and CONTINUATION.md, and `pb` merged `pa` without conflict:
```
git log --format='%h %s' $B..HEAD -- README.md   ->  merge commit, 'pb: README', 'pa: README+CONT'
git show --name-only --format= <merge commit>    ->  README.md        (no CONTINUATION.md)
```
`scripts/continuation-check.sh` lines 355-358 use that `git show --name-only` output, so the merge commit is listed as touching a watched file without CONTINUATION.md. The fixture shows the listing; that the check then reports DRIFT for it follows from those lines and was not run end to end on a real history: UNCONFIRMED. Whether a merge of main should count is the policy part of the item.

## VSC-610 (verify-upstream-sync.sh exit 1 with one undetermined row nobody named)
State: INVESTIGATION-NEEDED. In a fresh clone the script exits 2 (`constitution pin lacks scripts/sync/verify_upstream_parity.sh`), so the reported exit 1 was not reproduced. Known by header (lines 16-17): on a plain clone the private submodules `jobseeker_android_keys` and `jobseeker_firebase_config` are undetermined (VSC-466). To measure: run the script on a fully initialised checkout and record which row is undetermined and whether the wrapper's output names it.

## VSC-611 (which web address the Android CV prints: milosvasic.net or milosvasic.ru)
State: REPRODUCED as a fact, not a defect. `_tools/cv_android/build.py:39` `SITE1 = "https://www.milosvasic.net"`, lines 194 and 292 print it; `_tools/cv_android/build_ai.py:122` and `:174` reuse it. `curl -I https://www.milosvasic.net` answers `302` to `https://www.milosvasic.ru/` (read 2027-01-01). The choice is the operator's. Related, different address: VSC-578.

## VSC-612 (PR 265, constitution pin fbf8326a506e, parked)
State: REPRODUCED. PR 265 is OPEN and reads CONFLICTING (`gh pr view 265 --json state,mergeable`). Its files: CONTINUATION.md, helix-deps.yaml, submodules/constitution. The hardcoded-path gate baseline row is `.hardcoded-paths-baseline-allow:28` (`submodules/constitution/docs/CONTINUATION.md	9`), backed by `docs/zero-gap/guard-waivers.tsv:142` and `docs/governance/OPERATOR-DECISION-HARDCODED-PATHS-BASELINE-2026-12-28.md`. The pin adds one more host path to that file (9 becomes 10), per the coordinator's record; the count was not re-measured here.

## VSC-613 (no check that the tracked CV PDFs match their sources)
State: REPRODUCED as an absence. `assets/milosvasic.ru/static/cv/` tracks two PDFs. `_tools/career/check_positions.py` names only `downloads/...` copies (lines 60-61) and does not mention `static/cv`. History shows they drifted: commits `62d7a364` and `f5aa9164` regenerated them (the second: `16+ -> 15+ years`). Whether a byte comparison is even possible (build reproducibility) is INVESTIGATION-NEEDED.

## VSC-614 (merge commits carry no trailers and precheck does not ask for them)
State: ROOT-CAUSE KNOWN for the behaviour: the constitution's `scripts/review/lib/precheck_run.py` lines 213-215 skip commits with more than one parent (`merge commits carry no authored trailers`). The default merge message of main (`Merge pull request #273 ...`) has no `Roadmap-Item:` trailer. Whether that is the intended policy for §11.4.293 is the open question.

## VSC-615 (agent-admit.sh does not admit in arrival order)
State: MECHANISM READ IN THE CODE, effect UNREPRODUCED, so the cause of any reported wait is ROOT-CAUSE-UNCONFIRMED. `scripts/agent-admit.sh` lines 328-357 (the wait loop; lines 99-129 of revision 1 are configuration, not the loop): each waiter independently polls every 2 seconds, takes the ledger lock, and is admitted if a slot and the memory budget fit; there is no queue, so a small request can be admitted ahead of an older large one. Starvation of a large request was not run. Related: VSC-484 (budget bypasses), VSC-481.

## Not registered (did not reproduce)
- "agent-admit.sh is read from the faulted DATA7TB path": the canonical copy is tracked in this repository (`scripts/agent-admit.sh`) and the working tree of the operator checkout is on the root NVMe (`df` shows `/dev/nvme0n1p2` for it). No reference to DATA7TB appears in the script.
