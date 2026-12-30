# Operator decision: evidence-only pull requests are exempt from the slice limit

| Field | Value |
|---|---|
| Revision | 2 |
| Recorded | 2026-12-28 |
| Decision date | 2026-12-27 (answer to an interactive question; identifier UNCONFIRMED) |
| Instrument | `scripts/pre-review-checklist.sh` (registered as `pre-review-checklist`, proof `--prove-failure`) |
| Data | `slice_line_limit_exempt` in [`review-budget.yaml`](review-budget.yaml) |
| Items | VSC-559, Roadmap item VSC-436; the product side is JSK-130 (`vasic-digital/job_seeker` PR 501) |

## The decision

Pull requests that change only evidence under `evidence/` are exempt from the 400-line slice limit. The exemption is
recorded as data.

## What is exempt, exactly

A range is evidence-only when every changed path is a plain data file, starts with a declared `path_prefix` and ends in one
of that entry's `extensions`, or has a name in its optional `filenames` list. Then its lines do not count toward `slice_line_limit`.

- One other changed path ends the exemption for the whole range, and every line counts, evidence lines included.
- Plain data means git mode 100644 and no `#!` first line. Any other file is not exempt, whatever its extension.
  A script saved as `.txt` without `#!` and without the executable bit is not recognised as one.
- A symlink, a gitlink, `evidenceX/` and `docs/evidence/` are not exempt. The extension list
  is the one recorded for JSK-130; it narrows the decision to data files.
- `filenames: [SHA256SUMS]` is an addition here: a checksum list has no extension, and without it the evidence-only
  PR 494 of job_seeker stays refused. job_seeker must add the same line to its own data file to get the same result.
- The key is read from BASE, never from the pull request's own HEAD, so a pull request cannot grant itself the exemption.
  A repository without the key at BASE has no exemption.
- Only the `slice` rule is relaxed. `trailers`, `revision`, `counts` and `username` still apply.

A used exemption prints `NOTE slice: evidence-only range exempt by operator decision 2026-12-27: N file(s)`.

## Limits

The key is read line by line, not with a full YAML parser: each list stays on one line, and a list in any other form
exempts nothing. A line inside a multi-line text value that looks like `extensions: [js]` is read as a list, so the data must not hold one.
The checker judges path, mode and the first two bytes, not content: it does not show that a file under `evidence/` is genuine evidence. The review
still reads it. This tree has no root `evidence/` directory today; the key is declared so that both repositories
follow one rule.
