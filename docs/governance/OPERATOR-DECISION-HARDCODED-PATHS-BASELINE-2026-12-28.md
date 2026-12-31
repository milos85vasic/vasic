# Operator decision: gate 0 records 235 submodule files as counted baseline debt

| Field | Value |
|---|---|
| Revision | 5 (2026-12-31: amendment 4, 12 more occurrences) |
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

## Amendment 1 (2026-12-28): 14 occurrences that arrive with the constitution pin

The question said that moving the constitution pin by 72 commits (tooling and documents only, `Constitution.md` identical)
turns gate 0 red, because it adds 14 occurrences in 10 constitution files, and that no smaller bump avoids it. It named 9 as
real host paths and 5 as invented test data. The operator chose, verbatim (identifier UNCONFIRMED):

> Accept the 14 into the baseline

It covers exactly these files under `submodules/constitution/`, at pin `b3317accee17`:

| File | Occurrences | Kind |
|---|---|---|
| `docs/audit/prompt_history_gaps_2026_12_27.md` | 3 | real host path |
| `docs/operator_decisions/2026-12-18_unblock_answers.md` | 3 | real host path |
| `scripts/gates/cm_live_ab_harness_mutation_test.sh` | 1 | real host path |
| `tests/context/test_live_ab.sh` | 1 | real host path |
| `tests/context/test_live_ab_mutation.sh` | 1 | real host path |
| `tests/context/golden/48_read_env.json` | 1 | invented, test data |
| `tests/context/golden/49_write_key.json` | 1 | invented, test data |
| `tests/context/golden_independent/33_read_env.json` | 1 | invented, test data |
| `tests/context/golden_independent/34_edit_constitution.json` | 1 | invented, test data |
| `tests/context/shell_allow_cases.py` | 1 | invented, test data |

The table under "What is recorded" is the state before this amendment. With it, the constitution has 895 occurrences in 204
files and the total is 979 in 245. Nothing else changes: any further occurrence still fails and needs its own decision.
The proof cases B0 to B13 use planted fixtures and cover every row alike, so no case was added.

## Amendment 2 (2026-12-29): 10 occurrences that arrive with the next constitution pin

The question said that the bump to `e6c466735d12` (95 commits, no new rules) makes gate 0 report 10 new lines in 2
constitution files, 9 of them invented test data and 1 a host path default. The operator chose the option (identifier
UNCONFIRMED):

> Accept all 10 (Recommended)

It covers exactly these files under `submodules/constitution/`, at pin `e6c466735d12`:

| File | Occurrences | Kind |
|---|---|---|
| `tests/context/hook_cases.py` | 9 | invented, test data |
| `tests/speed/test_pr_metrics.sh` | 1 | real host path |

With it, the constitution has 905 occurrences in 206 files and the total is 989 in 247. Any further occurrence still fails
and needs its own decision.

## Amendment 3 (2026-12-30): 7 occurrences that arrive with the pin after that

The question said that the constitution moved again, to `ac64696d`, and that the bump adds 7 more gate 0 lines in 5
constitution files (host paths and invented test paths) on top of the 10 of amendment 2. The operator chose the option
(identifier UNCONFIRMED):

> Accept these 7 (Recommended)

It covers exactly these files under `submodules/constitution/`, at pin `ac64696d2665`:

| File | Occurrences | Kind |
|---|---|---|
| `docs/scripts/cm_context_hooks_registered_mutation_test.md` | 1 | real host path |
| `scripts/gates/cm_context_hooks_registered_mutation_test.sh` | 1 | real host path |
| `scripts/gates/cm_decision_layer_rule_delivered.sh` | 1 | invented, probe input |
| `tests/context/golden/63_jev_edit_path.json` | 1 | invented, test data |
| `tests/context/test_install_context_hooks.sh` | 3 | 1 real host path, 2 invented |

With it, the constitution has 912 occurrences in 211 files and the total is 996 in 252. This is not a standing rule: a
standing acceptance for later constitution bumps was offered and not chosen, so each bump with new lines asks again.

## Amendment 4 (2026-12-31): 12 occurrences in two containers test files

Umbrella PR #258 bumps `submodules/containers` to `d14b089338dd`. Two test files that exist only from that commit on fail
gate 0: `pkg/supervise/command_test.go` (11 lines) and `pkg/supervise/mount_binding_test.go` (1 line), all invented
test paths. The operator chose the option (identifier UNCONFIRMED):

> Baseline both files via a small PR (Recommended)

It covers exactly these files under `submodules/containers/`, at pin `d14b089338dd`:

| File | Occurrences | Kind |
|---|---|---|
| `pkg/supervise/command_test.go` | 11 | invented, test data |
| `pkg/supervise/mount_binding_test.go` | 1 | invented, test data |

With it, `submodules/containers` has 22 occurrences in 5 files. This is debt, not fixed; the fix lands upstream in
containers and returns as a pin bump. This is not a standing rule.
