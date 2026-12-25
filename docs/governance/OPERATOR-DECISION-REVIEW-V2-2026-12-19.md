# Operator decisions: review protocol v2 (anchor 11.4.276 H)

| Field | Value |
|---|---|
| Revision | 3 |
| Recorded | 2026-12-19 |
| Decision date | 2026-12-19 (answers to two multiple-choice questions in session; identifier UNCONFIRMED) |
| Canon | `submodules/constitution/Constitution.md` §11.4.276 (H.1), (H.2), (H.4), (H.5), (H.10) at pin `654a0f8d79ff` (the pin bump is a separate PR) |
| Declaration (DATA) | [`review-budget.yaml`](review-budget.yaml) |
| Checklist | `scripts/pre-review-checklist.sh` (registered as `pre-review-checklist`) |
| Scope | the `vasic` umbrella; `job_seeker` and `milosvasic.ru` are named by the decision but need the same data in their own repositories |

## Operator's order (as recorded in §11.4.276 H)

"We MUST HAVE resonable number of round for everything - less rounds but better and deeper fullfillment of work we do! We MUST NOT get stuck in endless rounds!"

## Decision 1 — late `important` finding (H.4)

Question: may a LATE review finding that is not a regression and is `important` (not critical) become a tracked follow-up instead of blocking the merge?
Answer: **"Yes, follow-up (Recommended)"**.

Effect: a non-regression `important` finding recorded in round 2 or later, off every (H.9) surface, is a tracked follow-up
(item id, named owner, deadline in the verdict) and the verdict is `GO-with-follow-ups`, never a clean GO. Regressions,
critical findings and findings on a (G.2)-excluded surface (data safety, security, host safety, §11.4.239 critical
invariants, proof of the batch) still block.

**Narrowed 2026-12-25 (revision 3).** The effect above is no longer applied. Canon §11.4.276(J.1), pinned since, grants the
follow-up only to a late `important` finding that concerns the test safety net alone; every other late `important` finding
blocks. The operator's answer is kept as recorded; [`review-budget.yaml`](review-budget.yaml) now carries the canon reading.
A consumer may not be laxer than canon.

## Decision 2 — PILOT values as declared data (H.1, H.2, H.5)

Question: adopt the PILOT review-budget values as declared data for the umbrella, job_seeker and milosvasic.ru: 3 rounds max per non-critical item, 15 reviewer mutants max in round 1, split slices over 400 changed lines?
Answer: **"Adopt 3 / 15 / 400 (Recommended)"**.

| Key | Value | Clause |
|---|---|---|
| `review_round_cap` | 3 | (H.5) |
| `reviewer_mutant_cap` | 15 | (H.2) |
| `slice_line_limit` | 400 | (H.1) |

These remain PILOT values tuned on the (H.8) log, not constitutional literals.

## Wording preserved, and what is not (VSC-461)

Revision 2 (2026-12-21). The operator's order above (as recorded in §11.4.276 H; its spelling is the operator's own and is not
corrected) and the two selected answer labels are carried verbatim; the question texts above are the conductor's wording. What is NOT preserved: the decision identifier (`UNCONFIRMED`), any free-text elaboration the operator may have typed beside the two
answers (only the selected option labels were recorded), and the operator's wording for the choice to delta-scan the
tracked workable-items DB (VSC-457, PR #177), for which no operator quotation is recorded in this repository. A reader must treat anything outside the quoted strings as the conductor's paraphrase.

## Honest boundary (§11.4.6, §11.4.297(G))

- PROVISIONAL. Nothing here is ENFORCED mechanically. The only reader of the data is the checklist script, and only
  for `slice_line_limit`; no gate counts review rounds, mutants or follow-ups in this repository.
- The checklist covers the documentation and trailer share of later findings (H.10 A1). It does not detect a bare
  local username without a path, and its quoted-count rule only compares one counted noun within one file.
- The constitution pin that carries (H) is bumped by a separate PR; until it lands, the canon text this record cites
  is not in this repository's own pin.

## Follow-ups (not done here)

1. `job_seeker`: declare the same three values and the H.4 decision as data in its own repository.
2. `milosvasic.ru`: same, in its own repository (live production site; no workflow change).
3. Wire `scripts/pre-review-checklist.sh` into the review-dispatch step once a delivery tool exists.
