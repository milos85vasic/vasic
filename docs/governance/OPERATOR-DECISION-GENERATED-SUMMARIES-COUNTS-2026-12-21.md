# Operator decision: generated tracker summaries are exempt from the pre-review `counts` rule

| Field | Value |
|---|---|
| Revision | 1 |
| Recorded | 2026-12-21 |
| Decision date | 2026-12-21 (answer to a multiple-choice question in session; identifier UNCONFIRMED) |
| Instrument | `scripts/pre-review-checklist.sh` (registered as `pre-review-checklist`, proof `--prove-failure`) |
| Roadmap item | VSC-436 |
| Scope | the `vasic` umbrella |

## The decision

Question put to the operator: the regenerated tracker summaries (`Issues_Summary.md`, `Fixed_Summary.md`, stale on main
by roughly thirty entries) trip the pre-review `counts` rule, which flags legitimate numbers quoted by different tracker rows
(for example the "0 of 691" figure in VSC-463). How should it be cleared?

Answer: **"Exempt generated summaries (Recommended)"**.

## What is exempt, exactly

Only the two files the tracker generator writes, matched by exact path (variable `GENSUM` in the script):

- `docs/workable-items/Issues_Summary.md`
- `docs/workable-items/Fixed_Summary.md`

Only the `counts` rule is relaxed for them; `trailers`, `revision`, `username` and `slice` still apply. Every other
`.md`, including a file named `Issues_Summary.md` at another path or `Other_Summary.md` beside them, is still checked.

## Why

The rule targets hand-written prose, where one noun quoted with two numbers in one paragraph is a likely slip. A
generated table legitimately quotes different numbers for the same noun in different rows.

## Never silent

Every run with the `counts` rule on prints `NOTE counts: generated summaries exempt by operator decision 2026-12-21: N
file(s)` (also when 0). Proof cases GS1-GS4 in `--prove-failure`: a generated summary with mixed counts is clean and
counted; the same content in a hand-written doc is still a finding; summary-named files at other paths are still
findings; the count line prints at 0.
