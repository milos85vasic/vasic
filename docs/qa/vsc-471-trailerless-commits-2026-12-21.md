# VSC-471: four commits of PR #162 without a proper Roadmap-Item trailer

| Field | Value |
|---|---|
| **Document** | `docs/qa/vsc-471-trailerless-commits-2026-12-21.md` |
| **Revision** | 1 |
| **Created** | 2026-12-21 |
| **Item** | VSC-471 (Task, owner conductor) |
| **Anchors** | §11.4.113 (no history rewrite), §11.4.276 (H.10)(A1), §11.4.293 (scope discipline), §11.4.6 |
| **Subject** | PR #162 `task/cv-main-chronology`, merged 2026-12-20T11:06:41Z as `96d92b45ebb08283160815c1c0bc0e65fa218e0f` (parents `1f6fe5f0900a` and `fbac2c3d2853`) |

## The four commits

Listed with `git log --no-merges --format='%H|%ad|%s' --date=iso 1f6fe5f0900a..fbac2c3d2853` (7 non-merge commits on the PR branch;
the four oldest are the ones VSC-471 names).

| # | Full sha | Subject | Author date | What the message carries |
|---|---|---|---|---|
| 1 | `3ab10409408a64c574cc8dacd471991f84a8de29` | feat(cv): align main EN CV Experience to the 2026-12-11 chronology (Svord, Enreach, Gelato, Deploy, Red Elf; Increment Loop removed) | 2026-12-18 08:25:28 +0100 | `Co-Authored-By:` only, no `Roadmap-Item:` line |
| 2 | `41c7590aa3bb859575a53e06a793179bdbcbcb02` | feat(career): align career profile to the 2026-12-11 chronology; keep engine stderr in helixtranslate-local | 2026-12-18 14:45:11 +0100 | `Co-Authored-By:` only, no `Roadmap-Item:` line |
| 3 | `c965c9bb34b605bb528e299bdfb4e69c1024bf7b` | feat(cv,career): RU and ES CV + career locale strings on the 2026-12-11 chronology (WIP: 12 languages pending) | 2026-12-18 17:09:01 +0100 | `Co-Authored-By:` only, no `Roadmap-Item:` line |
| 4 | `eb5e76745222fd6a29c5061fb7c37468c1be3ab5` | feat(cv,career): de zh hi ja ko ar tr CV + career locale strings on the 2026-12-11 chronology (5 languages pending) | 2026-12-19 05:28:24 +0100 | `Roadmap-Item: none (continuation of the CV chronology update already on PR #162; no CV workable item filed)`, then a blank line, then `Co-Authored-By:` |

Reason, per commit: 1 to 3 omit the trailer entirely; 4 names no workable item (`none`) and separates the trailer from
`Co-Authored-By:` by a blank line, which the repository rule (`Roadmap-Item:` directly above `Co-Authored-By:`) does not allow.
Whether a CV item should have existed is not decided here: `Roadmap-Item: none` was an author choice at the time, and §11.4.293
asks every commit to name the Roadmap item it serves (VSC-436 is the umbrella item that the three later commits cite).

**Three further commits of the same PR have a defect of a different kind**, outside the four VSC-471 names and recorded here so
the count of seven is not hidden: `32630eb2d102d1469a0735f84604fe9c5eb5c650`, `4cc3f8e5f683553034737ca835bf9ca12ef948e9` and
`fbac2c3d2853f208abfb6d27e06fa69f0b525668` (all 2026-12-20) carry `Roadmap-Item: VSC-436` with a blank line between it and
`Co-Authored-By:`. The item is named, the placement rule is broken.

## Which check should have caught it, and why it did not

The check is `scripts/pre-review-checklist.sh`, rule `trailers` (§11.4.276 (H.10)(A1)). Reproduction on the merged history,
using the script as it stands on main (`46de0d86af76`), with the other rules switched off so only `trailers` speaks:

```
$ PRC_DISABLE=revision,counts,username,slice bash scripts/pre-review-checklist.sh --root . --limit 99999 1f6fe5f0900a..eb5e76745222
FINDING trailers eb5e76745222: Roadmap-Item is not directly above Co-Authored-By
FINDING trailers c965c9bb34b6: Roadmap-Item is not directly above Co-Authored-By
FINDING trailers 41c7590aa3bb: Roadmap-Item is not directly above Co-Authored-By
FINDING trailers 3ab10409408a: Roadmap-Item is not directly above Co-Authored-By
pre-review-checklist: 4 finding(s) in 1f6fe5f0900a..eb5e76745222 -- do NOT dispatch the review
rc=1
```

Over the whole PR range `1f6fe5f0900a..fbac2c3d2853` the same command reports 7 `trailers` findings (the four above plus the three
spacing cases). The check detects all of them today, so it is not blind to this defect. Why it did not stop them, from the repository
history:

1. **Timing for the first four.** The checklist was added by `96f8cd12` (author date 2026-12-19 15:51:10 +0100) and reached main with
   PR #171 (merged 2026-12-19T14:54:25Z). All four named commits are older than that (the newest, number 4, is 2026-12-19 05:28:24 +0100), so when they were written
   no mechanical trailer check existed in the repository.
2. **No wiring.** The checklist is a script an author or conductor runs by hand. `grep -n -i 'roadmap-item' scripts/pre-push-gates.sh`
   returns nothing and `grep -c pre-review-checklist scripts/pre-push-gates.sh` prints 0; nothing runs it before a review
   dispatch or a merge. That is exactly the open item VSC-446 ("wire scripts/pre-review-checklist.sh into every review dispatch").
   The three later commits (2026-12-20, written after the checklist existed on main) were merged with a failing
   `trailers` rule; that no run of the checklist preceded the merge is inferred from the missing wiring, not observed.
3. **Declared boundary.** `docs/governance/OPERATOR-DECISION-REVIEW-V2-2026-12-19.md` already states that nothing in the checklist is
   ENFORCED mechanically and that wiring it into review dispatch is a follow-up.

Conclusion on the check question: the branch workflow check that should have caught it is `pre-review-checklist.sh` rule `trailers`;
it did not because it was not wired into any dispatch, merge or push step. The remedy is VSC-446, which stays open and is not
redone here.

## Decision the item text requires

VSC-471 acceptance has three parts:

1. The four commit hashes listed in docs/qa with the reason: done above.
2. "the merge was accepted under a recorded decision or the omission is noted as a known exception": the recorded decision for PR
   delivery is `docs/governance/OPERATOR-DECISION-PR-DELIVERY-2026-11-24.md` (merge commit, independent review agents), and it does
   not mention trailers. No operator decision accepting these four commits is recorded in this repository. The item's own text
   permits the second alternative, "the omission is noted as a known exception"; this document records it as a **known exception**
   (history is not rewritten, §11.4.113; PR #162 stays merged as `96d92b45ebb0`). That is a note of fact, not an operator
   acceptance, and the triage question to the operator ("accept as a recorded known exception?") is left standing for them to
   answer; nothing here claims they did.
3. "the branch workflow check that should have caught it is identified so the next branch is covered": identified above
   (`pre-review-checklist.sh` rule `trailers`). It is **not yet covering the next branch**, because it is not wired (VSC-446).

## Status of VSC-471 (revised after independent review)

VSC-471 is **open (Queued)**, not closed. Done: the four commits are listed with reasons, the omission is recorded as a known
exception (a note of fact, not an operator acceptance), and the check is identified. Not done: acceptance clause 3 says the check is
identified "so the next branch is covered", and it does not cover the next branch until it is wired into review dispatch. **Dependency:
VSC-446 (still Queued).** VSC-471 is to be closed together with VSC-446, or when that wiring exists. The operator triage question
(accept the exception as recorded?) is still open; if they reject it, the exception note is withdrawn.
