# Operator decision: gate 0 records 235 submodule files as counted baseline debt

| Field | Value |
|---|---|
| Revision | 1 |
| Recorded | 2026-12-28 |
| Decision date | 2026-12-28, 21:38 (answer to an interactive question; identifier UNCONFIRMED) |
| Instrument | `scripts/audit-hardcoded-paths.sh` (pre-push gate 0, registered as `hardcoded-paths`, proof `--prove-failure`) |
| Data | [`.hardcoded-paths-baseline-allow`](../../.hardcoded-paths-baseline-allow), waivers in [`guard-waivers.tsv`](../zero-gap/guard-waivers.tsv) |
| Amends | [the evidence exemption of 2026-12-16](OPERATOR-DECISION-HARDCODED-PATHS-EVIDENCE-2026-12-16.md) |
| Items | Roadmap item VSC-436 |

## The decision

The question said that on current main only gate 0 fails, with every occurrence inside a submodule, and asked how agents
should be allowed to push umbrella work. The operator chose, verbatim:

> A: Baseline the 235 files

## What is recorded

Measured at umbrella main `5899eaf3` with all 27 submodules at their pins:

| Submodule | Occurrences | Files |
|---|---|---|
| `submodules/constitution` | 881 | 194 |
| `workshop` | 44 | 24 |
| `job_seeker` | 28 | 13 |
| `submodules/containers` | 10 | 3 |
| `submodules/llms_verifier` | 2 | 1 |
| Total | 965 | 235 |

The umbrella's own files have none, and the baseline refuses a row that names one.

This amends the 2026-12-16 record on one point: `docs/Issues.*`, `docs/Fixed.*` and `docs/mission` of a submodule no longer
fail when they are listed at their exact count. The evidence exemption itself is unchanged.

## Rules

- Each row is path, count and reason. The live count must equal the row exactly.
- A new occurrence or a new file fails (rc 1).
- A row that is too high, or whose file is clean, also fails (rc 1): the slack could hide the next leak. The pull request
  that bumps the pin lowers or removes the row.
- A malformed row, a duplicate or a row outside an owned submodule gives no verdict (rc 2), which blocks the push.
- The total and every baselined file are printed on every run.
- An added or changed row needs a new waiver row, because gate Z0 checks every file whose name ends in `-allow`.
- The file holds paths and counts only. It must never quote content: this repository is public, and
  `workshop` and `job_seeker` are private.

This is debt, not a justification. Nobody has triaged the occurrences. Each fix lands in its own repository and returns as a pin bump.

## Limits

- The count is per line. If one offending line replaces another in the same file, or a second path is added to a line that
  already offends, the count stays the same and the gate does not see it.
- A pin bump that adds occurrences turns gate 0 red until they are fixed or the operator accepts new rows.
- The older `# BASELINE:` entries in `.hardcoded-paths-allow` are per file and have no count. This change does not touch them.

## Proof

`bash scripts/audit-hardcoded-paths.sh --prove-failure`, cases B0 to B13: a new file (B2), a grown count (B3), a removed row (B4),
a stale row (B5), slack (B6), an umbrella file (B7), malformed rows (B8 to B10), the unchanged evidence exemption (B11), a leak
in an umbrella file (B12) and a directory row (B13).
