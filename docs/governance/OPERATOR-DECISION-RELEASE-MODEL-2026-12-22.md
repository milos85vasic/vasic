# Operator decisions of the 2026-12-22 ballot: release model, tracker dispositions, trailer exception

| Field | Value |
|---|---|
| **Document** | `docs/governance/OPERATOR-DECISION-RELEASE-MODEL-2026-12-22.md` |
| **Revision** | 1 |
| **Date** | 2026-12-22 |
| **Decided by** | the operator (repository owner), answering a ballot of interactive choices; the operator mailbox (address withheld) is not reproduced anywhere |
| **Roadmap-Item** | VSC-436 |
| **Items** | VSC-471, VSC-409, VSC-433, VSC-434, VSC-408, VSC-464, VSC-424 |
| **Anchors** | §11.4.113 (no history rewrite), §11.4.122 (no silent removal), §11.4.124, §11.4.151, §11.4.292, §11.4.298, §11.4.6 |

Each answer below is binding. Where an answer is a recommended option of the ballot it is recorded as chosen, not as improved.

## 1. Release model (the standing rule)

> `NOTE: We are releasing separately milosvasic.ru and job seeker projects, each with its own version and version codes !!!`

`milosvasic.ru` and `job_seeker` are released **separately**. Each carries its **own version and its own version codes**. An umbrella
tag therefore identifies a state of this repository, not a product release. Ballot answers recorded with it:

| Question | Answer |
|---|---|
| Phones during the release candidate (RC 0.0.7) | Keep both Android phones attached, awake and unlocked all night until the RC finishes. |
| In-memory live-approval switch (ADR 0013) versus the decision of record "no live mode; the system must NEVER send an application" | Keep the switch; documents stay conservative. |
| HelixQA vision test `TestHelixQAVisionPerFrame` (needs `HELIX_VISION_ENDPOINT`, `JSK_VERIFY_VISION_BIN`) | Not required for the dev baseline; it stays listed as NOT RUN, never as a pass. |
| Firebase dev distribution of the signed dev debug APK | Dry-run first, then the operator gives an explicit APPROVE for each build. |
| `jobseeker_firebase_config` pointer and Firebase auth | Bump the pointer together with the VSC-468 `job_seeker` pin bump after the RC and its tag; keep token authentication. |
| VSC-473 (`~/.cache/claude-tmp`, 44,378 entries) | Deletion approved for entries older than 7 days that are unused and not worktrees; approved; execution is tracked separately and is not claimed here. |

## 2. Item decisions

| Item | Decision | Effect in this change |
|---|---|---|
| **VSC-471** | Accept the four trailer-less commits of PR #162 as a **recorded exception**; no history rewrite. | Decision recorded below. The item stays **Queued**: see "VSC-471 is not closed". |
| **VSC-409** | Archive `BUILD-2026-11-20.md`. | Landed in the companion PR (branch `task/umbrella-decisions-2026-12-22`): file moved with `git mv` to `docs/archive/plans/2026-11-19-milosvasic-ru-rework/`, index `docs/archive/INDEX.md`, docs-chain context updated. Nothing deleted. Item closed there. |
| **VSC-433**, **VSC-434** | Keep open as standing trackers (conditional SKIP-OK markers; live-production specs deferred to post-deploy). Closing would orphan 17 SKIP-OK markers that point at those ids. | Decision note on each item; both stay Queued. |
| **VSC-408** | The operator named `vasic-1.0.0-dev-0.0.8`, and also stated that the two products release separately. | Note on the item recording both; **no tag is created now.** |
| **VSC-464** | Arm the reproduction-closure gate after the first dev release of Job Seeker. | Note on the item; **nothing is armed now** (`states freeze` is not run). |
| **VSC-424** | Keep the old merged `task/*` remote branches for now. | Note on the item; no branch is deleted. |

## 3. VSC-471: the four commits and the exception

PR #162 `task/cv-main-chronology` was merged 2026-12-20 as `96d92b45ebb08283160815c1c0bc0e65fa218e0f`. Four of its commits lack a
`Roadmap-Item:` trailer that sits directly above `Co-Authored-By:` (full table in `docs/qa/vsc-471-trailerless-commits-2026-12-21.md`):

| # | Commit | Why it fails the rule |
|---|---|---|
| 1 | `3ab10409408a64c574cc8dacd471991f84a8de29` | no `Roadmap-Item:` line |
| 2 | `41c7590aa3bb859575a53e06a793179bdbcbcb02` | no `Roadmap-Item:` line |
| 3 | `c965c9bb34b605bb528e299bdfb4e69c1024bf7b` | no `Roadmap-Item:` line |
| 4 | `eb5e76745222fd6a29c5061fb7c37468c1be3ab5` | `Roadmap-Item: none (...)`, blank line before `Co-Authored-By:` |

**Why this cannot be fixed:** the commits are in `main` of a public repository with a merge commit above them; correcting them means
rewriting published history, which §11.4.113 forbids with or without approval. **Decision date:** 2026-12-22. The exception covers
only these four commits; the three further spacing-only cases of the same PR named in the qa document are not part of this decision.

### VSC-471 is not closed

The qa document records acceptance clause 3 ("the branch workflow check that should have caught it is identified so the next
branch is covered") as unmet until `scripts/pre-review-checklist.sh` is wired into review dispatch, which is **VSC-446 (still
Queued)**, and says VSC-471 closes with VSC-446. The operator's answer settles clause 2 (the exception is now an operator
acceptance, not only a note of fact) but does not change clause 3. Closing now would claim the next branch is covered when it is
not, so the item is left Queued with the decision recorded; it closes when VSC-446 does.

## 4. Honest boundary

Nothing here is enforced mechanically. No tag, branch deletion, freeze or Firebase distribution happened in this change.
Closure of VSC-409 is by operator decision plus a file move; its evidence class is documentary, not a live reproduction.
