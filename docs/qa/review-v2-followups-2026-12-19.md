# Review protocol v2 follow-ups and session items — evidence note

| | |
|---|---|
| **Document** | `docs/qa/review-v2-followups-2026-12-19.md` |
| **Revision** | 6 |
| **Created** | 2026-12-19 |
| **Anchors** | §11.4.276 (H.4), §11.4.15, §11.4.16, §11.4.148, §11.4.292, §11.4.300 |
| **Status of this document** | Evidence for items VSC-437 to VSC-456 in `docs/workable_items.db`. Items are registered by the canonical binary; this note is the evidence path they cite. |

## Item map

| Item | What | State |
|---|---|---|
| VSC-437 | Constitution pin bump `289c137b9a89` -> `654a0f8d79ff`, PR #170 | Completed (PR #170 merged as `15c23f6368c5e043fa015ba34df248ff76cab133`; see "Closure of VSC-437") |
| VSC-438 | Review protocol v2 decision record and `scripts/pre-review-checklist.sh`, PR #171 merged as `9f76511b4f91` | Completed |
| VSC-439 | F1 (important) empty range returns rc 0 | Queued, reproduced |
| VSC-440 | F2 only the first `Co-Authored-By` is validated | Queued, reproduced-live |
| VSC-441 | F3 `revision` rule satisfied by any prose mention in the first 40 lines | Queued, reproduced-live |
| VSC-442 | F4 `username` rule gaps (non-ASCII, binary, quoted filenames) | Queued, reproduced-live |
| VSC-443 | F5 binary files count 0 toward the slice limit | Queued, reproduced-live |
| VSC-444 | F6 `counts` rule noisy on large ranges; uppercase `.MD` skipped by `revision` | Queued, reproduced-live |
| VSC-445 | F7 usage text must state `--root` defaults to the script's own repository | Queued, reproduced-live |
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
the reviewer; they are reproduced below (section "Reproduction of F2 to F7").

## F-pins (VSC-448)

The nested pins of MVT, claude_toolkit, containers, open_design and verify lag their upstreams. They are owned upstream, so
nothing in this repository can close them; the item is recorded Operator-blocked with the unblock signal "upstream bumps
land and a fast-forward-only pin move is authorized".

## Closure of VSC-437 (review finding F-A)

PR #170 (constitution pin `289c137b9a89` -> `654a0f8d79ff`) is merged. Read-back from the clone:

```
$ git log --oneline -1 15c23f6368c5e043fa015ba34df248ff76cab133
15c23f63 Merge pull request #170 from milos85vasic/task/constitution-pin-654a0f8d
$ git ls-tree 15c23f6368c5e043fa015ba34df248ff76cab133 submodules/constitution
160000 commit 654a0f8d79ff5f14c7f1a16b084e6ebf7e9c7c0c	submodules/constitution
```

Landed on `main` by merge commit; this note does not claim the push to every other upstream (§11.4.299 read-back is a separate duty).

## Reproduction of F2 to F7 (live, 2026-12-19, `scripts/pre-review-checklist.sh` at `96f07a64`, throwaway scratch repo)

Each case is one commit on a scratch repo outside this tree, run as `bash scripts/pre-review-checklist.sh --root <scratch> --limit 400 main..HEAD`
(F5 uses `--limit 5`). A correct checker would return rc 1 for each; observed:

| Item | Adversarial input | Observed | Verdict |
|---|---|---|---|
| VSC-440 F2 | valid `Co-Authored-By: A <a@example.invalid>` followed by a second `Co-Authored-By: Bad Person` (no email) | rc=0 clean | reproduced-live |
| VSC-441 F3 | new `docs/f3.md` with no Revision header, prose line "we discussed the revision of this plan" | rc=0 clean | reproduced-live |
| VSC-442 F4 | added line `/home/<non-ASCII name>/x` | rc=0 clean | reproduced-live |
| VSC-443 F5 | 200000-byte random binary file added, `--limit 5` | rc=0 clean, binary counted 0 | reproduced-live |
| VSC-444 F6 | (a) two unrelated sections three-count and five-count lines for the same noun: rc=1 the counts rule names the noun with both numbers (false positive); (b) new `docs/F6.MD` with no Revision header: rc=0 clean | both halves observed | reproduced-live |
| VSC-445 F7 | `bash scripts/pre-review-checklist.sh -h \| grep -ci default` prints 0; run from `/` (not a git repo) with no `--root`, `HEAD~1..HEAD` resolves against the script's own repository, rc=0 | usage is silent on the default | reproduced-live |

Control: `bash scripts/pre-review-checklist.sh --prove-failure` rc 0, `20 cases, 20 passed, 0 failed`, so the checker does catch its documented plain cases; the
rc=0 results above are gaps, not a dead checker. Honest boundary: these are host-fixture reproductions of a read-only script (surface host-only), which is what the
defect class is; no fix is made here.

## Provenance (review finding F-B)

VSC-437 to VSC-448 carried no `item_provenance` row. Rows were added with the umbrella tool (`_tools/workable-items` `provenance`, `INSERT OR REPLACE` on `item_provenance`),
one per item, source `docs/qa/review-v2-followups-2026-12-19.md`, evidence class `document-assertion` for closed items and `undetermined` for open ones.

## Update 2026-12-19: VSC-439..445 fixed in PR

The gaps recorded above for `scripts/pre-review-checklist.sh` (F1-F7, VSC-439..445) are fixed in the PR titled "fix(review): pre-review-checklist F1-F7"; the signatures above describe the script before that change and are kept as history. Each fix has a bad case and a control in `--prove-failure` (36 cases). Tracker closure is a later change.

## Closure of VSC-439 to VSC-445 (2026-12-19)

PR #175 (`task/vsc439-445-pre-review-checklist`) is merged as `027adade0c8f5e3f068ff0f62f6e70cd42217ec0`. Read from a fresh clone at that commit:

```
$ bash scripts/pre-review-checklist.sh --prove-failure | tail -1; echo rc=$?
MUTATION PROOF: 36 cases, 36 passed, 0 failed (M-* are the 5 rule mutations, each shown caught and shown rule-specific; F1-F7 add a bad case and a control per fix)
rc=0
```

| Item | Fix in the diff of PR #175 | Bad case and control in `--prove-failure` |
|---|---|---|
| VSC-439 F1 | `rev-list --count BASE..HEAD` must be above 0, else rc 2 | "F1: empty range H..H is rc 2", "F1: reversed range is rc 2" |
| VSC-440 F2 | every `Co-Authored-By:` line is checked for a non-empty email | "F2: second Co-Authored-By without email is a finding", "F2 control" |
| VSC-441 F3 | the revision rule needs a Revision header line, not a prose mention | "F3: prose mention of revision is a finding", "F3 control" |
| VSC-442 F4 | non-ASCII names, quoted file names and binary files are scanned | "F4" cases, four |
| VSC-443 F5 | a binary file weighs max(1, ceil(KiB)) lines | "F5: a 60 KiB binary counts toward the slice limit" |
| VSC-444 F6 | counts rule per paragraph; extension compared case-insensitively | "F6" and "F3/F6" cases |
| VSC-445 F7 | usage header states `--root` defaults to the script's own repository | "F7: -h says --root defaults to the script's own repository" |

The reproduction records of the earlier sections are kept (reproduction state stays `reproduced-live`). The independent review of PR #175 raised five minor findings, registered as VSC-449 to VSC-453 (owner `conductor`, deadline "with the next checklist change"):
VSC-449 non-integer Revision value accepted, VSC-450 bare `/home/alice` without trailing slash, VSC-451 `-h` prints 3 extra code lines (`sed -n 2,29p` should be `2,26p`), VSC-452 the placeholder exemption `[%$][^/]*` also passes `/home/$alice/`, VSC-453 lowercase `co-authored-by` is a finding.

## Further items registered 2026-12-19

- VSC-454: per-gate timing log and T0 to T3 tiering in `scripts/pre-push-gates.sh` (§11.4.276(I); constitution placeholders CON-PENDING-GATE-TIMING-STORE, CON-PENDING-GATE-RATCHETS).
- VSC-455: `job_seeker` release-candidate run `job_seeker-0.1.0-dev-0.0.2`, verdict FAIL (Operator-blocked). Evidence: PR #417 merged as `8f695ae0` in `vasic-digital/job_seeker`; hardening coverage floors 5 BELOW and 11 NO FLOOR; fix PRs #418 to #422 under review. Owed by the operator: ADR 0021 Operator-Accepted line, credentials `JSK_FULL_TERMS_ACCEPTED` and `JSK_ANDROID_SIGN_HOOK_DEBUG`, Windows, macOS and iOS hardware.
- VSC-456: umbrella `job_seeker` pointer bump after the coverage PRs merge, then a new RC run under a new dev version.

## Reproduction and closure of VSC-457, closure of VSC-449 to VSC-453 (2026-12-19)

PR #177 (merged as `7ada2796a494f305db5593c6a879a32c8d1ef834`) delta-scans the tracked workable-items DB in
`scripts/pre-review-checklist.sh` and, after its round 1 review, validates listed DBs and reads the DB list from BASE.

VSC-457 recorded RED then GREEN, host fixture (scratch git repo outside the tree: base commit holds a valid SQLite DB at
`docs/workable_items.db` and `delta_scanned_binaries: [docs/workable_items.db]`; head commit overwrites that path with a
non-database file holding a home path with a real name; the old script is `scripts/pre-review-checklist.sh` at `5a2b9cfc`, the new one at
`7ada2796`):

```
--- old (5a2b9cfc)
NOTE username: 1 binary file(s) scanned as bytes
pre-review-checklist: clean in 6fd105b8..HEAD (1 commit(s), limit 400)
rc=0
--- new (7ada2796)
UNDET cannot dump docs/workable_items.db at 6fd105b8... or HEAD: not a valid SQLite database, so the delta cannot be determined (rc 2, never clean)
rc=2
```

VSC-449 to VSC-453: each acceptance named a bad case and a control in `--prove-failure`; PR #177 added them (cases VSC-449
x2, VSC-450, VSC-452 bad and control, VSC-453, VSC-451) and the registry note in `docs/check-registry.md` states each
behaviour (VSC-453 documents the strict case-sensitive form, which its acceptance allowed).

Follow-ups registered from the PR #177 review: VSC-458 (`[]` fallback of `delta_scanned_binaries`), VSC-459 (BLOB blind
spot documented), VSC-460 (`delta_scanned_binaries` is umbrella-only), VSC-461 (decision record operator quotation),
VSC-462 (PR body note on a dirty containers gitlink). VSC-446 (wiring into every review dispatch) is NOT closed by #177.

Recorded RED/GREEN for VSC-449 to VSC-453 (scratch repo outside the tree, old script = `c9f5f0fc`, new = `7ada2796`, `rc` of
`--root <scratch> --limit 400 BASE..HEAD`): VSC-449 `| Revision | N/A |` old rc=0, new rc=1; VSC-450 added line
with a home prefix and a real name, no trailing slash, old rc=0, new rc=1; VSC-452 added a home path whose name is a dollar sign plus a real-looking name, old rc=0, new rc=1; VSC-451 `-h` prints lines
matching `^(set -u|HERE=)` old 2, new 0; VSC-453 a lowercase `co-authored-by:` trailer is a finding in both (old rc=1, new
rc=1): the item's acceptance allowed documenting the strict form, which #177 did in the usage header and the registry note.

## Doc follow-ups VSC-458 to VSC-462, VSC-465, VSC-466 (2026-12-21)

Closed (Completed): VSC-458, VSC-459, VSC-460, VSC-461, VSC-466. Left open with a status note in the item: VSC-462, VSC-465.

| Item | What changed | Evidence |
|---|---|---|
| VSC-458 | `[]` is not an off switch: stated in the usage header of `scripts/pre-review-checklist.sh` and in `docs/governance/review-budget.yaml`; `--prove-failure` case "VSC-458" shows a real name added in a DB row is still caught when the base declares `delta_scanned_binaries: []` | `bash scripts/pre-review-checklist.sh -h` shows the paragraph; proof result below |
| VSC-459 | BLOB limit stated beside the key in `review-budget.yaml`; `--prove-failure` case "VSC-459" shows a home path stored as `X'hex'` is not seen (rc 0, documented limit) | `bash scripts/pre-review-checklist.sh --prove-failure` result below |
| VSC-460 | `review-budget.yaml` names `delta_scanned_binaries` as umbrella-only and optional, with the script default stated | `grep -n 'UMBRELLA-ONLY' docs/governance/review-budget.yaml` |
| VSC-461 | `docs/governance/OPERATOR-DECISION-REVIEW-V2-2026-12-19.md` (Revision 2) states what wording is verbatim and that the identifier and any free-text wording are not preserved | section "Wording preserved, and what is not (VSC-461)" |
| VSC-462 | convention recorded in `docs/check-registry.md`; NOT closed, because nothing enforces it or has the checklist report a dirty gitlink | open |
| VSC-465 | usage header of `scripts/verify-upstream-sync.sh` states the labels are remote-perspective; NOT closed, because the local-side `rev-list --left-right --count` classification is not implemented | open |
| VSC-466 | expected exit 2 on a plain clone stated in the usage header and in `docs/release-process.md` | `bash scripts/verify-upstream-sync.sh -h` |

Proof run (2026-12-21, THROUGH `agent-admit.sh --slots 1 --wait 3600`, ADMITTED after a long wait; one admitted wrapper ran the two mutants and then the real battery). The VSC-458 case asserts the distinguishing text `DB delta adds home path` and the absence of `binary file contains`, because both finding kinds start with `FINDING username`.

```
real script        : MUTATION PROOF: 67 cases, 67 passed, 0 failed          (REAL rc=0)
mutant m458 (`[]` treated as "no delta scan": dlist returns '-' when the key is present but empty)
                   : 67 cases, 65 passed, 2 failed -> both VSC-458 cases FAIL (want rc 0 got 1), VSC-459 ok     (MUTANT rc=1)
mutant m459 (BLOB blind spot closed: X'hex' hex-decoded before the home-path scan)
                   : 67 cases, 66 passed, 1 failed -> the VSC-459 case FAILS (want rc 0 got 1), VSC-458 ok       (MUTANT rc=1)
```

Mutants were scratch copies run with `PRC_PROVE_TARGET`; the real script is unchanged by them.

VSC-471 revision after independent review: the item was closed too early and is reopened (Queued). Its clause 3 ("so the next branch is covered") depends on VSC-446, still Queued.

VSC-471 has its own note: `docs/qa/vsc-471-trailerless-commits-2026-12-21.md`. It is OPEN (Queued): identification and the known-exception record are done, but "the next branch is covered" depends on VSC-446 (wire the checklist into review dispatch, still Queued); close VSC-471 together with VSC-446. The operator triage question stays open.
