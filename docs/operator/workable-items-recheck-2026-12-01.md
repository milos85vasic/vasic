# Workable items: elapsed-date re-checks, 2026-12-01

| | |
|---|---|
| Date | 2026-12-01 |
| Gate | `bash scripts/verify-workable-items.sh` |
| Rule applied | Coordinator instruction of 2026-12-01: never move a date just to pass; re-check each item and record the result; what cannot be re-checked stays failing |
| Work item | VSC-436 |

The gate stays RED with the same 53 umbrella validator findings. The database is unchanged: no recheck date moved, no
item was closed, no plan date was edited, and WSP-169 was not touched. No re-checked item had a recorded block that
still matched the facts in full, so none was re-affirmed. Re-checks below ran at `2164a4e` with submodules at the
recorded gitlinks, except the VSC-398 preflight, which ran in the main checkout at `93d1e15`. `workshop` and
`ai_interviewing` were not opened.

## Re-checked, recorded block no longer matches the facts (stay failing)

None of these was re-dated or closed. `gap close` needs RED and GREEN evidence records for one check plus independent
verifier and reviewer verdicts, which this pass did not produce. "Proof text present" means a `--prove` string is in the
script; the proofs were not run here.

| Id | What was seen |
|---|---|
| LMV-002 | Of the 12 scripts the item names (`submodules/llms_verifier` at `94e666d416f0`), 3 have a sibling proof in `scripts/prove-challenge-gates.sh` and 9 do not; the proofs were not re-run. `docs/operator-decisions-2026-10-14-session.md` #7 and the item's diary record that the work was authorised, and partial work landed, so the block's edit-ban and gitlink-bump reasons are out of date. No keep/retire decision for the two historical `verify_*` scripts was found; that part is still open |
| LMV-003 | Both scripts named by the item in `submodules/llms_verifier` at `94e666d416f0` now always run `go build` |
| VSC-285 | `GITFLIC_TOKEN` and `GITVERSE_TOKEN` are set (presence only). `docs/operator-decisions-2026-10-14-session.md` #14 records: leave the 6 rows unverified. `scripts/verify-provider-ci.sh`, run in a checkout without `workshop` and `ai_interviewing`, found no upstream on either host and returned rc 2 overall, so the tokens were not exercised |
| VSC-362 | Same document, #15: the operator decided to repair the rows. The block still says nothing decides it. Whether the repair was done was not checked |
| VSC-367 | `.claude/settings.json` wires `scripts/hooks/guard-project-catalogue.sh`. The item's measurable target (refusals, false refusals, latency) was not re-measured |
| VSC-368 | Decision #13 authorised the cascade. Of the probed copies, only `submodules/qa` differs from the common blob and has no proof text. `workshop` and `ai_interviewing` copies not probed |
| VSC-369 | Decision #13. No proof text in the family's scripts in `containers`, `qa`, `challenges` and `llms_verifier`; present in the other probed modules |
| VSC-370 | Decision #13. Proof text present for the named challenges in `LLMProvider`, `RAG` and `llm_provider` |
| VSC-371 | Decision #13. Proof text present in the compile, functionality and unit scripts of `RAG` and `security` |
| VSC-398 | `node _tests/preflight.js`: chromium, firefox and webkit launched and closed, 69 routes, READY, rc 0 |
| VSC-293 | Decision #20 authorised fixes per owning repository, so "this wave may not edit" is out of date for non-frozen repositories. `workshop` is frozen today. `scripts/audit-hardcoded-paths.sh` over the full fleet at `93d1e15` was red (rc 1) and printed baselined debt |

## Open items with an elapsed plan date (V-G10, 19)

No command re-dates an open item's `plan_due`, so all stay failing.

| Id | Re-check result |
|---|---|
| CON-002 | The constitution pin equals upstream HEAD (`2c0b3ad16a12`, `git ls-remote`). Closure candidate; it can go stale again |
| PSG-007 | Still unfixed: `os.WriteFile` at `pkg/passage/registry.go:672` and `:945` and `pkg/passage/symbol.go:286` (passage `9d97166c481b`) |
| VSC-354 | The 11,101-line figures at lines 81, 88 and 591 of `docs/constitution-adoption/INVENTORY.md` are now marked historical. Other figures in sections 2 and 3 were not checked |
| VSC-378 | Gate 1 still runs `go test ./...` with no executed-test count. Gate 6 was not checked |
| VSC-379 | `git grep 'zero-gap-evidence.sh record'` over `scripts/` finds only the recorder and its class script |
| VSC-380 | `docs/zero-gap/anchor.json` is absent |
| VSC-028 | UNCONFIRMED: no execution record for the audit was located by a keyword search of `docs/` |
| HQA-001, MON-001, VSC-349, VSC-351, VSC-356, VSC-357, VSC-358 | Not re-measured: each needs a per-figure judgement over many documents |
| AII-002, VSC-396, WSP-151, WSP-165, WSP-166 | Not re-checked: `ai_interviewing` and `workshop` items are outside this pass; VSC-396 is the elapsed-dates work itself |

## Not re-checked (stay failing)

- `workshop` or `ai_interviewing` is needed: VSC-070, VSC-078, VSC-079, VSC-125, VSC-300, VSC-301, VSC-293 (workshop part),
  AII-003, AII-004, AII-005, WSP-028, WSP-042, WSP-054, WSP-060, WSP-062, WSP-066, WSP-068, WSP-125, WSP-167, WSP-168.
- WSP-169 (V-G1, V-G6): untouched by decision.
- V-G8: `submodules/_private` and `submodules/spec-kit-epic` have no identifier; naming them is an operator decision.

## Next steps (not done here)

1. Close the candidates through `gap close` with recorded RED/GREEN runs and independent verdicts: LMV-003, VSC-370,
   VSC-371, VSC-398, CON-002, and VSC-367 and VSC-354 after their remaining checks. New evidence records must not
   capture a home-directory working path, or they add findings to the hardcoded-path audit.
2. Operator or owning agent: re-word or re-scope the stale blocks (LMV-002, VSC-285, VSC-362, VSC-368, VSC-369, VSC-293).
3. The V-G10 items need either the work done or a reviewed `gap replan` command.

The VSC-362 and VSC-293 stored blocks date from before the decisions quoted above.
