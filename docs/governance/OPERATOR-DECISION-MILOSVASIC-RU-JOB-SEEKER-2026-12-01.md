# Operator decision: continue milosvasic.ru and job_seeker to full completion

| Field | Value |
|---|---|
| Revision | 1 |
| Recorded | 2026-12-01 |
| Decision date | 2026-12-01 (operator instruction in session; turn identifier UNCONFIRMED) |
| Workable item | VSC-436 in `docs/workable_items.db` (cite as `Roadmap-Item: VSC-436`) |
| Scope | `milosvasic.ru` and `job_seeker`, plus the umbrella changes that serve them |

## The order, verbatim (spelling preserved)

> "Do exhaustive check firat, then continue where our Pi agent has stopped - continue to full completion of all work
> for milosvasic.ru and job_seeker"

The operator's recorded answer to the follow-up question: **"MVP plus product"**.

## The constraint, verbatim (spelling preserved)

> "We are not touchinf any of ai_interviewing or workshop Submodules! They MUST BE as they are all the time! Nothing
> major which would break them! Pay attention that milosvasic.ru is LIVE production running GitHub pages website!"

## What this means for a change that cites VSC-436

- Order of work: an exhaustive check first, then continuation of the unfinished work.
- `ai_interviewing` and `workshop` are not touched: no content edit, no gitlink or `helix-deps.yaml` ref change,
  no push. They stay as they are.
- `milosvasic.ru` is live production published by its GitHub Pages workflow; a change there must not break it.
- Nothing else is amended: independent review (§11.4.142), pull-request delivery
  ([`OPERATOR-DECISION-PR-DELIVERY-2026-11-24.md`](OPERATOR-DECISION-PR-DELIVERY-2026-11-24.md)) and the
  force-push ban (§11.4.113) apply unchanged.

## Honest boundary (§11.4.6)

- The quotations reached the recording agent through the brief of the coordinating agent that holds the operator
  session; the recording agent did not observe the operator turn itself.
- The wording of the question answered by "MVP plus product" was not part of that brief and is UNKNOWN here. What
  exactly "MVP" and "product" contain is therefore not defined by this record.
- No script checks that a commit citing VSC-436 stays inside this scope.
