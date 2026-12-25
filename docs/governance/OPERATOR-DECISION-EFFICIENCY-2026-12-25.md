# Operator decisions of 2026-12-25: development-cycle efficiency

| Field | Value |
|---|---|
| Revision | 1 |
| Recorded | 2026-12-25 |
| Decision date | 2026-12-25 (answers to three multiple-choice questions in session; identifier UNCONFIRMED) |
| Roadmap-Item | VSC-436 |
| Canon | `submodules/constitution/Constitution.md` §11.4.276 (I), (J) and §11.4.290, read at pin `3b38c3722ac9` |
| Declaration (DATA) | [`efficiency-adoption.yaml`](efficiency-adoption.yaml), [`review-budget.yaml`](review-budget.yaml) |
| Scope | how `job_seeker` pushes are gated, and how heavy agent jobs share the development host. Product behaviour, `milosvasic.ru` and the release gates are not touched |

## Decisions

The answers are the option labels the operator selected. The question texts are the conductor's wording.

### 1. Affected-only gates for documentation pushes

Question: "Constitution speed rule §11.4.276(I.2): for docs-only pushes to job_seeker, run only the affected gates (fall back to the full set when unsure, full sweep behind it) instead of the full ~1 h hook. Adopt it?"
Answer: **"Adopt, after 0.0.9 tag (Recommended)"**.

### 2. Reuse of a green verdict

Question: "Reuse a green gate verdict for the identical commit (authors, reviewers and the m3w push repeat the same suite today)? Canon calls it a design note only."
Answer: **"Adopt for same-commit reruns (Recommended)"**.

This covers the identical commit only. The conditions of (J.6) apply, and the release retest of §11.4.40 is not covered.

### 3. Heavy admission slots

Question: "Raise heavy admission slots from 2 to 3 (canon formula gives 3 at 6 GB per job)? The agent advises moving work trees and Go caches to the NVMe first because the rotating disk is already saturated."
Answer: **"NVMe first, then 3 slots (Recommended)"**.

The limit stays at its current default until the move is done and measured.

## Order of work

| When | What | Item |
|---|---|---|
| Now | Review dispatch routine in [`../AGENT_GUARDRAILS.md`](../AGENT_GUARDRAILS.md) | VSC-446 stays open for the wiring |
| Now | Late-finding rule narrowed to canon (J.1) in `review-budget.yaml` | done with this record |
| Now, for new items | `PROVISIONAL-DONE` and `VERIFIED-DONE` labels | VSC-482 |
| Any time, as its own pull request | Shrink the four root carriers | VSC-483 |
| When no heavy job is running | Move work trees and Go caches to the NVMe, then raise the slot limit | VSC-481 |
| After the 0.0.9 tag | Gate timing log, roster, shards | VSC-480 |
| After the 0.0.9 tag | Affected-only tier | VSC-478 |
| After the 0.0.9 tag | Verdict reuse | VSC-479 |

The `job_seeker` work waits because its mutation evidence covers every tracked path outside `evidence`: any merge to its main
makes the running mutation evidence stale. The operator tied only the first decision to the tag; applying the same wait to
verdict reuse and to VSC-480 follows from that fact and is the conductor's sequencing.

## Honest boundary (§11.4.6, §11.4.297(G))

- PROVISIONAL. Nothing here is ENFORCED. No script or gate reads `efficiency-adoption.yaml`, and none reads the late-finding
  keys of `review-budget.yaml`.
- Every `job_seeker` push still runs the full set of gates, no verdict is reused, and the slot limit is unchanged.
- The review dispatch routine is followed by discipline only.
- No time saving is claimed; none has been measured.
