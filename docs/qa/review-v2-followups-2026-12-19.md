# Review protocol v2 follow-ups and session items — evidence note

| | |
|---|---|
| **Document** | `docs/qa/review-v2-followups-2026-12-19.md` |
| **Revision** | 1 |
| **Created** | 2026-12-19 |
| **Anchors** | §11.4.276 (H.4), §11.4.15, §11.4.16, §11.4.148, §11.4.292, §11.4.300 |
| **Status of this document** | Evidence for items VSC-437 to VSC-448 in `docs/workable_items.db`. Items are registered by the canonical binary; this note is the evidence path they cite. |

## Item map

| Item | What | State |
|---|---|---|
| VSC-437 | Constitution pin bump `289c137b9a89` -> `654a0f8d79ff`, PR #170 | In progress (PR open, not merged at the time of writing) |
| VSC-438 | Review protocol v2 decision record and `scripts/pre-review-checklist.sh`, PR #171 merged as `9f76511b4f91` | Completed |
| VSC-439 | F1 (important) empty range returns rc 0 | Queued, reproduced |
| VSC-440 | F2 only the first `Co-Authored-By` is validated | Queued |
| VSC-441 | F3 `revision` rule satisfied by any prose mention in the first 40 lines | Queued |
| VSC-442 | F4 `username` rule gaps (non-ASCII, binary, quoted filenames) | Queued |
| VSC-443 | F5 binary files count 0 toward the slice limit | Queued |
| VSC-444 | F6 `counts` rule noisy on large ranges; uppercase `.MD` skipped by `revision` | Queued |
| VSC-445 | F7 usage text must state `--root` defaults to the script's own repository | Queued |
| VSC-446 | F-wire: run `scripts/pre-review-checklist.sh` in every review dispatch | Queued |
| VSC-447 | F-data: declare review-budget data (3/15/400, H.4 flag) in `job_seeker` and `milosvasic.ru` | Queued |
| VSC-448 | F-pins: five lagging nested constitution pins are upstream-owned | Operator-blocked (upstream-owned) |

F1 to F7 come from the independent review of PR #171. Under §11.4.276 H.4 each is a tracked follow-up with owner
`conductor` and deadline "with the next checklist-wiring change". The PR #171 verdict is GO-with-follow-ups.

## Reproduction of F1 (recorded RED, 2026-12-19, fresh clone at `9f76511b4f91`)

```
$ H=$(git rev-parse HEAD); bash scripts/pre-review-checklist.sh $H..$H; echo rc=$?
pre-review-checklist: clean in 9f76511b4f91eb4152b54b45160b49b49a49565e..9f76511b4f91eb4152b54b45160b49b49a49565e (0 commit(s), limit 400)
rc=0
```

An empty range reviews nothing and reports clean. Required behaviour: rc 2 (cannot determine). F2 to F7 were reported by
the reviewer and were NOT re-reproduced here: their reproduction state stays `UNSET`.

## F-pins (VSC-448)

The nested pins of MVT, claude_toolkit, containers, open_design and verify lag their upstreams. They are owned upstream, so
nothing in this repository can close them; the item is recorded Operator-blocked with the unblock signal "upstream bumps
land and a fast-forward-only pin move is authorized".
